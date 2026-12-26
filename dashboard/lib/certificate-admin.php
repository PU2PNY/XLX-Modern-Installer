<?php
declare(strict_types=1);

/*
 * "Certificates" section of the private Admin. The Admin page owns the login
 * and the CSRF check; this file only runs after both succeeded.
 */

require_once dirname(__DIR__) . '/certificado-config.php';

function cert_t(string $key): string
{
    static $texts = null;
    $texts ??= json_decode((string)@file_get_contents(__DIR__ . '/certificate-texts.json'), true) ?: [];
    return (string)($texts[cert_locale()][$key] ?? $texts['en'][$key] ?? $key);
}

/** @return array{0:string,1:bool,2:string} message, failed, audit event */
function cert_admin_save(array $post, string $passwordHash): array
{
    $text = static fn(string $key): string => is_string($post[$key] ?? null) ? trim($post[$key]) : '';
    if (!password_verify($text('cert_password'), $passwordHash)) {
        return [cert_t('bad_password'), true, 'certificates_denied'];
    }

    $settings = cert_settings(true);
    $anniversary = $text('cert_anniversary');
    $newDate = $text('cert_new_date');
    $newTitle = $text('cert_new_title');
    foreach ([$anniversary, $newDate] as $value) {
        if ($value !== '' && !cert_valid_month_day($value)) {
            return [cert_t('bad_date'), true, 'certificates_invalid'];
        }
    }
    if ($newDate !== '' && $newTitle === '') {
        return [cert_t('bad_title'), true, 'certificates_invalid'];
    }
    if ($newDate === '' && $newTitle !== '') {
        return [cert_t('bad_date'), true, 'certificates_invalid'];
    }

    // Only dates that were on the screen may change; other countries keep their choices.
    $shown = array_column(cert_calendar_entries($settings), 'slug');
    $kept = array_filter((array)($post['cert_dates'] ?? []), 'is_string');
    $disabled = array_merge(array_diff($settings['disabled'], $shown), array_diff($shown, $kept));

    $remove = array_filter((array)($post['cert_remove'] ?? []), 'is_string');
    $custom = array_values(array_filter(
        $settings['custom'],
        static fn(array $item): bool => !in_array($item['id'], $remove, true)
    ));
    if ($newDate !== '') {
        $custom[] = [
            'id' => bin2hex(random_bytes(4)),
            'date' => $newDate,
            'title' => $newTitle,
            'subtitle' => $text('cert_new_subtitle'),
        ];
    }

    $saved = cert_save_settings([
        'enabled' => $text('cert_enabled') === 'yes',
        'country' => $text('cert_country'),
        'international' => $text('cert_international') === 'yes',
        'anniversary' => $anniversary,
        'disabled' => $disabled,
        'custom' => $custom,
    ]);
    return $saved
        ? [cert_t('saved'), false, 'certificates_saved']
        : [cert_t('fail'), true, 'certificates_fail'];
}

function cert_admin_render(string $csrf, string $formAction): void
{
    $e = static fn(string $value): string => htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    $t = static fn(string $key): string => $e(cert_t($key));
    $settings = cert_settings(true);
    $year = (int)(new DateTimeImmutable('now', cert_timezone()))->format('Y');

    $rows = [];
    foreach (cert_calendar_entries($settings) as $entry) {
        $date = cert_rule_date($entry['rule'], $year);
        if ($date !== null) {
            $rows[] = [$date, (string)$entry['slug'], cert_text($entry['title'])];
        }
    }
    usort($rows, static fn(array $a, array $b): int => $a[0] <=> $b[0]);
    ?>
<style>.cert-admin label{display:block;margin:12px 0 4px}.cert-admin label.line{display:flex;gap:9px;align-items:center;min-height:40px;margin:2px 0}.cert-admin .line input{width:20px;height:20px;min-width:20px;margin:0;flex:none}.cert-admin input[type=text],.cert-admin input[type=password],.cert-admin select{width:100%;max-width:440px;box-sizing:border-box;padding:11px;font-size:16px;border-radius:9px;border:1px solid #37577f;background:#071423;color:#e8f0ff}.cert-admin h3{margin:22px 0 4px}.cert-dates{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,270px),1fr));gap:0 18px}.cert-admin b.day{min-width:92px;color:#9fd0ff;font-weight:700}</style>
<section class="p cert-admin" id="certificates">
 <div class="section-head"><div><h2><?=$t('menu')?></h2><p class="sub"><?=$t('intro')?></p></div></div>
 <p><b><?=$t('today')?>:</b> <?=$settings['enabled'] ? $e(cert_current_campaign()['title']) : $t('off')?></p>
 <form method="post" action="<?=$e($formAction)?>">
  <input type="hidden" name="csrf" value="<?=$e($csrf)?>"><input type="hidden" name="action" value="certificates_save">
  <label class="line"><input type="checkbox" name="cert_enabled" value="yes"<?=$settings['enabled'] ? ' checked' : ''?>> <?=$t('enabled')?></label>
  <label for="cert_country"><?=$t('country')?></label>
  <select id="cert_country" name="cert_country"><?php foreach (cert_calendars()['countries'] as $code => $country): ?><option value="<?=$e((string)$code)?>"<?=$code === $settings['country'] ? ' selected' : ''?>><?=$e($country['name'])?></option><?php endforeach; ?></select>
  <label class="line"><input type="checkbox" name="cert_international" value="yes"<?=$settings['international'] ? ' checked' : ''?>> <?=$t('international')?></label>
  <label for="cert_anniversary"><?=$t('anniversary')?></label>
  <input id="cert_anniversary" type="text" name="cert_anniversary" maxlength="5" pattern="\d{2}-\d{2}" placeholder="07-22" value="<?=$e($settings['anniversary'])?>">

  <h3><?=$t('custom')?></h3><p class="sub"><?=$t('custom_help')?></p>
  <?php if (!$settings['custom']): ?><p class="sub"><?=$t('none')?></p><?php endif; ?>
  <?php foreach ($settings['custom'] as $item): ?><label class="line"><input type="checkbox" name="cert_remove[]" value="<?=$e($item['id'])?>"> <?=$t('remove')?>: <b class="day"><?=$e($item['date'])?></b> <?=$e($item['title'])?></label><?php endforeach; ?>
  <label for="cert_new_date"><?=$t('date')?></label><input id="cert_new_date" type="text" name="cert_new_date" maxlength="5" pattern="\d{2}-\d{2}" placeholder="07-22">
  <label for="cert_new_title"><?=$t('title')?></label><input id="cert_new_title" type="text" name="cert_new_title" maxlength="80">
  <label for="cert_new_subtitle"><?=$t('subtitle')?></label><input id="cert_new_subtitle" type="text" name="cert_new_subtitle" maxlength="120">

  <h3><?=$t('dates')?></h3><p class="sub"><?=$t('dates_help')?></p>
  <div class="cert-dates"><?php foreach ($rows as [$date, $slug, $title]): ?><label class="line"><input type="checkbox" name="cert_dates[]" value="<?=$e($slug)?>"<?=in_array($slug, $settings['disabled'], true) ? '' : ' checked'?>> <b class="day"><?=$e(cert_format_date($date))?></b> <span><?=$e($title)?></span></label><?php endforeach; ?></div>

  <label for="cert_password"><?=$t('password')?></label><input id="cert_password" type="password" name="cert_password" autocomplete="current-password" required>
  <p><button><?=$t('save')?></button></p>
 </form>
</section>
<?php
}
