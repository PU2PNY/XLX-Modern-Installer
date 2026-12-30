    auto header = [](const char *call, uint16 sid) {
      CCallsign my(call), rpt1(call), rpt2("XLX026"), ur("CQCQCQ");
      rpt1.SetModule('B'); rpt2.SetModule('C');
      return new CDvHeaderPacket(my,ur,rpt1,rpt2,sid,0);
    };
    CIp ipA("127.0.0.2"),ipB("127.0.0.4");
    CClient *a=new CDextraClient(CCallsign("PU2AAA"),ipA,'C',1);
    CClient *b=new CDextraClient(CCallsign("PU2BBB"),ipB,'C',1);
    auto clients=g_Reflector.GetClients(); clients->AddClient(a); clients->AddClient(b);
    auto *h=header("PU2AAA",31001);
    // Check constructor module and header identity before the test.
    if(h->GetRpt2Module()!='C') { std::cout<<"FIXTURE_HEADER_INVALID "<<h->GetRpt2Module()<<std::endl; std::_Exit(3); }
    CPacketStream *stream=g_Reflector.OpenStream(h,a);
    if(!stream) {std::cout<<"FIXTURE_OPEN_FAILED"<<std::endl;std::_Exit(4);}
    auto pending = [&](CClient *cl,const char *cs,uint16 sid) {
      auto *p=header(cs,sid); bool accepted=g_Reflector.TryLateEntry(p,cl);
      if(!accepted)delete p; return accepted;
    };
    bool collision=pending(b,"PU2BBB",31001);
    if(collision)g_Reflector.CancelPendingEntry(31001);
    bool master=pending(a,"PU2AAA",31003);
    if(master)g_Reflector.CancelPendingEntry(31003);
    bool legitimate=pending(b,"PU2BBB",31002);
    std::cout<<"CHECK collision="<<collision<<" master="<<master<<" legitimate="<<legitimate<<std::endl;
    g_Reflector.ReleaseClients();
    g_Reflector.CloseStream(stream);
    bool promoted=stream->IsOpen() && stream->GetStreamId()==31002;
    std::cout<<"CHECK promoted="<<promoted<<std::endl;
    if(promoted)g_Reflector.CloseStream(stream);
    bool reopened=stream->IsOpen() && stream->GetStreamId()==31002;
    std::cout<<"CHECK reopened="<<reopened<<std::endl;
    std::_Exit(0);

