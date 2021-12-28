Create Procedure stage.sp_CustomTrackChange_Ally_FMLA_Payroll (
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Sean Macklin 10-Feb-2014

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate		DateTime
	Declare	@sRunDate		VarChar(8)
	Declare @RowCount		Int

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22054
	 SET  @intJobID			= 3060
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	Set @varStoredProc = 'sp_CustomTrackChange_Ally_FMLA_Payroll'

	Begin Try

		If (@intTrackChanges=1)
		Begin

			/******************************************************************
			  Set Run Date
			*******************************************************************/	
			Set @varLogMsg = 'Set Run Date'	

			Exec sp_mapGetDBRegValue @intClientID, 
									@intJobID, 
									'JobRunDate',
									@vcRegValue OUTPUT
										
			If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
			Begin
				Set @runDate = GetDate()
			End
			Else
			Begin
				Set @runDate = Convert (DateTime, @vcRegValue)
			End

			Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
			Set @vcRegValue = NULL

			Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Error out STD Records with Blank Effective Date
			*************************************************************************/	
			Set  @varLogMsg = 'Error out STD Records with Blank Effective Date'
			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
--				And D.KeyField2 = 'LOA'
--				And D.KeyField3 = 'STD'
				And D.Field9 Is Null
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
			/*************************************************************************
			Error out Future Events.
			*************************************************************************/	
			Set  @varLogMsg = 'Error out Future Events'

			Update D
				Set mapErrorCode = 90,
					Field40 = 90,
					Field41 = 90,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 <> 'RFL'
				And Convert (VarChar,Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime),112) > @sRunDate
				
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold PLP and CLS records if prior to RFL record sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold PLP and CLS records if prior to RFL record sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 = 'RFL'
				And A.KeyField3 = 'RFL'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('PLP','CLS')
				And IsNull (D.Field42,'') <> 'NPP'
				And Cast (Stuff (Stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime) <= Cast (Stuff (Stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Once the LOA LTD has been provided on the feed do not send the CLS or FML on the feed.
			*************************************************************************/	
			Set  @varLogMsg = 'Once the LOA LTD has been provided on the feed do not send the PLP,MIL,DIS, STD, CLS or FML on the feed'

			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Outer Join DataIOGenericFMLA DLTD
				On	DLTD.mapJobId = D.mapJobId
				And DLTD.Field2 = D.Field2
				And DLTD.Field8 = D.Field8
				And DLTD.KeyField2 = 'LOA'
				And DLTD.KeyField3 = 'LTD'
				And DLTD.mapRecordType = 'DT'
				And DLTD.mapDirectionFlag = 0
				And DLTD.mapErrorCode Is Null
				And IsNull (DLTD.mapActionCode,'') <> 'T'
				And DLTD.Field8 = D.Field8
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.Field8 = D.Field8
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'LTD'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And IsNull (D.mapActionCode,'') <> 'T'
				And A.Field8 = D.Field8
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('FML','CLS','STD','PLP','MIL','DIS','WKC', 'CGR','PAR','PER')
				And (   DLTD.KeyField1 Is Not Null
					 or A.KeyField1 Is Not Null)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			If the FML is open then do not send the CLS for the STD closure
			*************************************************************************/	
			Set  @varLogMsg = 'If the FML is open then do not send the CLS for the STD closure'

			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Outer Join DataIOGenericFMLA DRFL
				On	DRFL.mapJobId = D.mapJobId
				And DRFL.Field2 = D.Field2
				And Abs (DateDiff (dd,Cast (Stuff (Stuff(D.Field8,3,0,'/'),6,0,'/') As DateTime), Cast (Stuff (Stuff(DRFL.Field8,3,0,'/'),6,0,'/') As DateTime))) < 7
				And DRFL.KeyField1 <> D.KeyField1
				And Not (   (DRFL.KeyField2 = 'LOA' And DRFL.KeyField3 = 'CLS')
						 or (DRFL.KeyField2 = 'RFL' And DRFL.KeyField3 = 'RFL'))
				And DRFL.mapRecordType = 'DT'
				And DRFL.mapDirectionFlag = 0
				And DRFL.mapErrorCode Is Null
				And IsNull (DRFL.mapActionCode,'') <> 'T'
				And DRFL.KeyField1 <> D.KeyField1
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And Abs (DateDiff (dd,Cast (Stuff (Stuff(D.Field8,3,0,'/'),6,0,'/') As DateTime), Cast (Stuff (Stuff(A.Field8,3,0,'/'),6,0,'/') As DateTime))) < 7
				And A.KeyField1 <> D.KeyField1
				And Not (   (A.KeyField2 = 'LOA' And A.KeyField3 = 'CLS')
						 or (A.KeyField2 = 'RFL' And A.KeyField3 = 'RFL'))
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And IsNull (A.mapActionCode,'') <> 'T'
			Left Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.KeyField1 = A.KeyField1
				And D2.KeyField2 = 'LOA'
				And D2.KeyField3 In ('CLS')
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And IsNull (A.mapActionCode,'') <> 'T'
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('CLS')
				And (   DRFL.KeyField1 Is Not Null
					 or A.KeyField1 Is Not Null)
				And D2.KeyField1 Is Null

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Don't send RFL with the same RFL date as previous sent one for Employee
			*************************************************************************/	
			Set  @varLogMsg = 'Do not send RFL with the same RFL date as previous sent one for Employee'

			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField2 = 'RFL'
				And A.KeyField3 = 'RFL'
				And A.Field9 = D.Field9
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'RFL'
				And D.KeyField3 In ('RFL')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Do not send CLS if an RFL with the same Effective Date has been sent
			*************************************************************************/	
			Set  @varLogMsg = 'Do not send CLS if an RFL with the same Effective Date has been sent'

			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Outer Join DataIOGenericFMLA DRFL
				On	DRFL.mapJobId = D.mapJobId
				And DRFL.Field2 = D.Field2
				And DRFL.KeyField2 = 'RFL'
				And DRFL.KeyField3 = 'RFL'
				And DRFL.Field8 = D.Field8
				And DRFL.Field9 = D.Field9
				And DRFL.mapRecordType = 'DT'
				And DRFL.mapDirectionFlag = 0
				And DRFL.mapErrorCode Is Null
				And IsNull (DRFL.mapActionCode,'') <> 'T'
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField2 = 'RFL'
				And A.KeyField3 = 'RFL'
				And A.Field8 = D.Field8
				And A.Field9 = D.Field9
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('CLS')
				And D.Field51 Is Null
				And (   DRFL.KeyField1 Is Not Null
					 or A.KeyField1 Is Not Null)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Clear mapActionCode of PLP Change Records where only the Effective Date has Changed,
			 unless the previous sent record was not the same Action/Action Reason
			*************************************************************************/	
			Set  @varLogMsg = 'Clear mapActionCode of LOA Change Records where only the Effective Date has Changed'

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 = D.KeyField2
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90')
				And IsNull (A.Field41,'')  Not In ('90')
				And A.Field49 > IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And (   A2.KeyField1 = A.KeyField1
										 or (    A2.Field2 = A.Field2
											 And A2.Field8 = A.Field8))
									And A2.KeyField2 In ('LOA','NPP','PLA')
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 In ('CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'PLP'
				And D.Field1 = A.Field1
				And D.Field2 = A.Field2
				And D.Field3 = A.Field3
				And D.Field4 = A.Field4
				And D.Field5 = A.Field5
				And D.Field6 = A.Field6
				And D.Field7 = A.Field7
				And IsNull (D.Field42,'') <> 'NPP'

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Clear mapActionCode of STD Change Records where only the Effective Date has Changed,
			 unless the previous sent record was not the same Action/Action Reason
			*************************************************************************/	
			Set  @varLogMsg = 'Clear mapActionCode of STD Change Records where only the Effective Date has Changed'

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 In ('LOA','PLA')
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90')
				And IsNull (A.Field41,'')  Not In ('90')
				And A.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And (   A2.KeyField1 = A.KeyField1
										 or (    A2.Field2 = A.Field2
											 And A2.Field8 = A.Field8))
									And A2.KeyField2 = 'LOA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join ArchiveDataIOGenericFMLA ARFL
				On	ARFL.mapJobId = D.mapJobId
				And (   ARFL.KeyField1 = D.KeyField1
					 or (    ARFL.Field2 = D.Field2
						 And ARFL.Field8 = D.Field8))
				And ARFL.KeyField2 In ('LOA','RFL')
				And ARFL.KeyField3 In('CLS','RFL')

				And ARFL.mapRecordType = 'DT'
				And ARFL.mapDirectionFlag = 0
				And IsNull (ARFL.mapErrorCode,'')  Not In ('90')
				And IsNull (ARFL.Field41,'')  Not In ('90')
				And ARFL.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = ARFL.mapJobId
									And (   A2.KeyField1 = ARFL.KeyField1
										 or (    A2.Field2 = ARFL.Field2
											 And A2.Field8 = ARFL.Field8))
									And A2.KeyField2 = 'LOA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 = 'LOA'
				And D2.KeyField3 = 'PLP'
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And D2.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 In ('LOA','PLA')
				And D.KeyField3 In ('CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
				And D.Field1 = A.Field1
				And D.Field2 = A.Field2
				And D.Field3 = A.Field3
				And D.Field4 = A.Field4
				And D.Field5 = A.Field5
				And D.Field6 = A.Field6
				And D.Field7 = A.Field7
				And D2.KeyField1 Is Null
				And (Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,A.Field9),3,0,'/'),6,0,'/') As DateTime),112) <= Convert (VarChar,Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime),112) or (D.KeyField2 <> 'NPP' And D.KeyField3 <> 'MIL'))
------------------------------------
--				And Not (	Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,A.Field9),3,0,'/'),6,0,'/') As DateTime),112) >= Convert (VarChar,Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime),112)
--						 And Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,D.Field9),3,0,'/'),6,0,'/') As DateTime),112) <= Convert (VarChar,Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime),112))
--				And Not (	Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,'01011900'),3,0,'/'),6,0,'/') As DateTime),112) >= Convert (VarChar,Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime),112)
--						 And Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,'12312900'),3,0,'/'),6,0,'/') As DateTime),112) <= Convert (VarChar,Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime),112))
				And Not (	IsNull (ARFL.Field49,'19000101') >= A.Field49
						 And IsNull (ARFL.Field49,'30001231') <=D.Field49)
------------------------------------

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Clear mapActionCode of LTD PLP Change Records where only the Effective Date has Changed,
			 unless the previous sent record was not the same Action/Action Reason
			*************************************************************************/	
			Set  @varLogMsg = 'Clear mapActionCode of LTD LOA Change Records where only the Effective Date has Changed'

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOClaim CL
				On	CL.mapJobId = D.mapJobId
				And	CL.ClaimId = D.KeyField1
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 = D.KeyField2
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90')
				And IsNull (A.Field41,'')  Not In ('90')
				And A.Field49 > IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And (   A2.KeyField1 = A.KeyField1
										 or (    A2.Field2 = A.Field2
											 And A2.Field8 = A.Field8))
									And A2.KeyField2 In ('LOA')
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 In ('LTD')
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'PLA'
				And D.KeyField3 = 'PLP'
				And D.Field1 = A.Field1
				And D.Field2 = A.Field2
				And D.Field3 = A.Field3
				And D.Field4 = A.Field4
				And D.Field5 = A.Field5
				And D.Field6 = A.Field6
				And D.Field7 = A.Field7
				And IsNull (D.Field42,'') <> 'NPP'
				And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Clear mapActionCode of LTD Change Records where only the Effective Date has Changed,
			 unless the previous sent record was not the same Action/Action Reason
			*************************************************************************/	
			Set  @varLogMsg = 'Clear mapActionCode of LTD Change Records where only the Effective Date has Changed'

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOClaim CL
				On	CL.mapJobId = D.mapJobId
				And	CL.ClaimId = D.KeyField1
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 In ('PLA')
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90')
				And IsNull (A.Field41,'')  Not In ('90')
				And A.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And (   A2.KeyField1 = A.KeyField1
										 or (    A2.Field2 = A.Field2
											 And A2.Field8 = A.Field8))
									And A2.KeyField2 = 'PLA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join ArchiveDataIOGenericFMLA ARFL
				On	ARFL.mapJobId = D.mapJobId
				And (   ARFL.KeyField1 = D.KeyField1
					 or (    ARFL.Field2 = D.Field2
						 And ARFL.Field8 = D.Field8))
				And ARFL.KeyField2 = 'RFL'
				And ARFL.KeyField3 = 'RFL'
				And ARFL.mapRecordType = 'DT'
				And ARFL.mapDirectionFlag = 0
				And IsNull (ARFL.mapErrorCode,'')  Not In ('90')
				And IsNull (ARFL.Field41,'')  Not In ('90')
				And ARFL.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = ARFL.mapJobId
									And (   A2.KeyField1 = ARFL.KeyField1
										 or (    A2.Field2 = ARFL.Field2
											 And A2.Field8 = ARFL.Field8))
									And A2.KeyField2 = 'PLA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 = 'PLA'
				And D2.KeyField3 = 'PLP'
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And D2.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 In ('LOA')
				And D.KeyField3 In ('LTD')
				And D.Field1 = A.Field1
				And D.Field2 = A.Field2
				And D.Field3 = A.Field3
				And D.Field4 = A.Field4
				And D.Field5 = A.Field5
				And D.Field6 = A.Field6
				And D.Field7 = A.Field7
				And D2.KeyField1 Is Null
				And (Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,A.Field9),3,0,'/'),6,0,'/') As DateTime),112) <= Convert (VarChar,Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime),112) or D.KeyField2 <> 'NPP')
				And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


			/*************************************************************************
			 Clear mapActionCode of NPP STD Change Records where only the Effective Date has Changed,
			 unless the previous sent record was not the same Action/Action Reason
			*************************************************************************/	
			Set  @varLogMsg = 'Clear mapActionCode of NPP STD Change Records where only the Effective Date has Changed'

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And (   A.KeyField1 = D.KeyField1
					 or (    A.Field2 = D.Field2
						 And A.Field8 = D.Field8))
				And A.KeyField2 = 'NPP'
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90')
				And IsNull (A.Field41,'')  Not In ('90')
				And A.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And (   A2.KeyField1 = A.KeyField1
										 or (    A2.Field2 = A.Field2
											 And A2.Field8 = A.Field8))
									And A2.KeyField2 = 'LOA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join ArchiveDataIOGenericFMLA ARFL
				On	ARFL.mapJobId = D.mapJobId
				And (   ARFL.KeyField1 = D.KeyField1
					 or (    ARFL.Field2 = D.Field2
						 And ARFL.Field8 = D.Field8))
				And ARFL.KeyField2 = 'RFL'
				And ARFL.KeyField3 = 'RFL'
				And ARFL.mapRecordType = 'DT'
				And ARFL.mapDirectionFlag = 0
				And IsNull (ARFL.mapErrorCode,'')  Not In ('90')
				And IsNull (ARFL.Field41,'')  Not In ('90')
				And ARFL.Field49 >= IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = ARFL.mapJobId
									And (   A2.KeyField1 = ARFL.KeyField1
										 or (    A2.Field2 = ARFL.Field2
											 And A2.Field8 = ARFL.Field8))
									And A2.KeyField2 = 'LOA'
									And IsNull (A2.mapErrorCode,'') Not In ('90')
									And IsNull (A2.Field41,'')  Not In ('90')
									And A2.KeyField3 = 'PLP'
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Left Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 = 'LOA'
				And D2.KeyField3 = 'PLP'
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And D2.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'NPP'
				And D.KeyField3 In ('STD','DIS','WKC')
				And D.Field1 = A.Field1
				And D.Field2 = A.Field2
				And D.Field3 = A.Field3
				And D.Field4 = A.Field4
				And D.Field5 = A.Field5
				And D.Field6 = A.Field6
				And D.Field7 = A.Field7
				And D2.KeyField1 Is Null
				And (Convert (VarChar,Cast (Stuff (stuff(IsNull (ARFL.Field9,A.Field9),3,0,'/'),6,0,'/') As DateTime),112) <= Convert (VarChar,Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime),112) or D.KeyField2 <> 'NPP')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Hold CLS Records where the previous sent record was RFL
			*************************************************************************/	
			Set  @varLogMsg = 'Hold CLS Records where the previous sent record was RFL'

			Update D
				Set mapErrorCode = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And IsNull (A.mapErrorCode,'')  Not In ('90','98','99')
				And A.Field49 = IsNull ((Select MAX (A2.Field49)
								 From ArchiveDataIOGenericFMLA A2
									Where A2.mapJobId = A.mapJobId
									And A2.KeyField1 = A.KeyField1
									And IsNull (A2.mapErrorCode,'') Not In ('90','98','99')
									And A2.mapRecordType = 'DT'
									And A2.mapDirectionFlag = 0),'')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'CLS'
				And A.KeyField3 = 'RFL'
				And D.Field51 Is Null

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			If a claim has LOA STD and PLA only send the PLA row. 
			*************************************************************************/	
			Set  @varLogMsg = 'If a claim has LOA STD and PLA only send the PLA row'
			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'PLA'
				And A.KeyField3 = 'STD'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
------------------------------------------------------------------------
				And A.Field9 = D.Field9
------------------------------------------------------------------------
			Left Outer Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 = 'PLA'
				And D2.KeyField3 = 'STD'
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And D2.mapActionCode In ('N','C')
------------------------------------------------------------------------
				And D2.Field9 = D.Field9
------------------------------------------------------------------------
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
				And (   A.mapRecordID Is Not Null
					 or D2.mapRecordID Is Not Null)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold FML record if PLP row sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold FML record if PLP row sent'
			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'PLP'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'FML'

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold FML PLP record if CLS row sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold FML PLP record if CLS row sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'CLS'
				And A.Field8 = D.Field8
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'PLP'

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold Claim CLS record if FML PLP row sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold Claim CLS record if FML PLP row sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'PLP'
				And A.Field8 = D.Field8
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.mapActionCode In ('N','C')
			Inner Join DataIOClaim Cl
				On	Cl.mapJobId = D.mapJobId
				And Cl.ClaimId = D.KeyField1
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'CLS'
				And D.KeyField1 <> A.KeyField1

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold STD record if DIS record sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold STD record if DIS record sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'DIS'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And IsNull (A.mapActionCode,'N') In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'STD'
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold RFL record if STD record sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold RFL record if STD record sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 In ('LOA','PLA')
				And A.KeyField3 In ('CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And IsNull (A.mapActionCode,'') In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'RFL'
				And D.KeyField3 = 'RFL'
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Exclude Open Decpen and closed Term on same day
			*************************************************************************/	
			Set  @varLogMsg = 'Exclude Open Decpen and closed Term on same day'

			Update D
				Set mapErrorCode = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'CLS'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'PLP'

			Set @RowCount = @@rowcount

			Update D
				Set mapErrorCode = 97,
					Field41 = 97,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'LOA'
				And A.KeyField3 = 'PLP'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode = 97
				And A.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'CLS'
				And Not Exists (Select * From ArchiveDataIOGenericFMLA A
								Where	A.mapJobId = D.mapJobId
									And A.mapRecordType = 'DT'
									And A.mapDirectionFlag = 0
									And A.mapErrorCode Is Null
									And A.KeyField1 = D.KeyField1)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @RowCount + @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Only Send one PLP Record for Employee
			   If a PLP record is created by both Claim and FML, both with the same 
			   Effecive Date the only send on record.  (Field30 is set for Claim records
			   and Null for FML records)
			*************************************************************************/	
			Set  @varLogMsg = 'Only Send one PLP Record for Employee'
			
			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA DFML
				On	DFML.mapJobId = D.mapJobId
				And DFML.Field2 = D.Field2
				And DFML.KeyField1 <> D.KeyField1
				And DFML.KeyField2 = 'LOA'
				And DFML.KeyField3 = 'PLP'
				And DFML.mapRecordType = 'DT'
				And DFML.mapDirectionFlag = 0
				And DFML.mapErrorCode Is Null
				And DFML.mapActionCode In ('N','C')
				And DFML.Field30 Is Not Null
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 In ('PLP')
				And D.Field30 Is Null

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @RowCount + @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Hold LOA STD If NPP STD Record Exists
			*************************************************************************/	
			Set  @varLogMsg = 'Hold LOA STD If NPP STD Record Exists'
			
			Update D
				Set mapActionCode = Null,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Outer Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.Field2 = D.Field2
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 = 'NPP'
				And D2.KeyField3 = 'STD'
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.mapErrorCode Is Null
				And Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime) <= Cast (Stuff (stuff(D2.Field9,3,0,'/'),6,0,'/') As DateTime)
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = 'NPP'
				And A.KeyField3 = 'STD'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime) <= Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime)
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'STD'
				And (   D2.KeyField1 Is Not Null
					 or A.KeyField1 Is Not Null)

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @RowCount + @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold CLS row if two records to be sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold CLS row if two records to be sent'
			Update D
				Set mapErrorCode = 99,
					Field40 = 99,
					Field41 = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField3 <> 'CLS'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.mapActionCode In ('N','C')
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'CLS'
				And (  Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As DateTime) >= Cast (Stuff (stuff(A.Field9,3,0,'/'),6,0,'/') As DateTime)
					 or A.KeyField3 <> 'PLP')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold CLS row if no record has previously been sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold CLS row if no record has previously been sent'

			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField3 <> 'CLS'
				And IsNull (A.Field41,'') <> '90'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'LOA'
				And D.KeyField3 = 'CLS'
				And A.KeyField1 Is Null
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold RFL row if no record has previously been sent
			*************************************************************************/	
			Set  @varLogMsg = 'Hold RFL row if no record has previously been sent'
/*
			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
/*
			Left Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField3 <> 'RFL'
--				And IsNull (A.Field41,'') <> '90'
				And A.Field41 Is Null
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
*/
			Left Join DataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField3 <> 'RFL'
--				And A.Field41 Is Null
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And Abs (DateDiff (dd,Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date),Cast (Stuff (stuff(A.Field8,3,0,'/'),6,0,'/') As Date))) <= 7
			Left Join DataIOFMLEventSTDClaim STD
				On	STD.mapJobId = D.mapJobId
				And STD.EventId = D.KeyField1
			Left Join DataIOGenericFMLA A2
				On	A2.mapJobId = D.mapJobId
				And A2.KeyField1 = STD.ClaimId
				And A2.KeyField3 <> 'RFL'
--				And A2.Field41 Is Null
				And A2.mapRecordType = 'DT'
				And A2.mapDirectionFlag = 0
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'RFL'
				And D.KeyField3 = 'RFL'
				And A.KeyField1 Is Null
				And A2.KeyField1 Is Null				
*/
			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Left Join ArchiveDataIOGenericFMLAHistory A
				On A.mapJobId = D.mapJobId
				And A.Field2 = D.Field2
				And A.KeyField3 <> 'RFL'
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapActionCode In ('N','C')
				And A.mapErrorCode Is Null
				And (   Abs (DateDiff (dd,Cast (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/') As Date),Cast (Stuff (stuff(A.Field8,3,0,'/'),6,0,'/') As Date))) <= 7
					 or A.Keyfield1 = D.KeyField1)
			Left Join DataIOFMLEventSTDClaim STD
				On	STD.mapJobId = D.mapJobId
				And STD.EventId = D.KeyField1
			Left Join ArchiveDataIOGenericFMLAHistory A2
				On	A2.mapJobId = D.mapJobId
				And A2.KeyField1 = STD.ClaimId
				And A2.KeyField3 <> 'RFL'
				And A.mapActionCode In ('N','C')
				And A.mapErrorCode Is Null
				And A2.mapRecordType = 'DT'
				And A2.mapDirectionFlag = 0
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')
				And D.KeyField2 = 'RFL'
				And D.KeyField3 = 'RFL'
				And A.KeyField1 Is Null
				And A2.KeyField1 Is Null

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			 Resend previous days held records even if Termed
			*************************************************************************/	
			Set  @varLogMsg = 'Resend previous days held records even if Termed'
			
			Update D
				Set mapActionCode = 'C',
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = D.KeyField2
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.mapErrorCode Is Null
				And A.Field40 = '99'
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode = 'T'

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
			/*************************************************************************
			Mark Termed PLP/STD Records to resend if readded
			*************************************************************************/	
			Set  @varLogMsg = 'Mark Termed PLP/STD Records to resend if readded'

			Update D
				Set Field40 = 96,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.KeyField3 In ('PLP','CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
				And KeyField2 <> 'PLA'
				And D.mapActionCode In ('T')
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/

			/*************************************************************************
			Save Sent Date on DataIO Record
			*************************************************************************/	
			Set  @varLogMsg = 'Save Sent Date on DataIO Record'

			Update D
				Set Field49 = Case
								When D.mapErrorCode Is Null And IsNull (D.mapActionCode,'T') <> 'T' Then @sRunDate
								Else IsNull (A.Field49, @sRunDate)
							  End,
					Field70 = D.Field9,
					Field9 = Case
								When	D.mapErrorCode Is Not Null
									And IsNull (D.mapActionCode,'T') <> 'T' 
									And IsNull (D.mapErrorCode,'') <> 97
									And D.KeyField3 In ('PLP','CGR','DIS','FML','MIL','PAR','PER','STD','WKC')
								Then IsNull (A.Field9,D.Field9)
								Else D.Field9
							  End
			From DataIOGenericFMLA D
			Left Outer Join ArchiveDataIOGenericFMLA A
				On A.mapJobId = D.mapJobId
				And A.KeyField1 = D.KeyField1
				And A.KeyField2 = D.KeyField2
				And A.KeyField3 = D.KeyField3
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		End

	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End


go
dba.stagetodbo
go
