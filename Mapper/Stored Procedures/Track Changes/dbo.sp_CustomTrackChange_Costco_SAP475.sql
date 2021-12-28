Create Procedure stage.sp_CustomTrackChange_Costco_SAP475 (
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

Authors : Sean Macklin	24-Jan-2018 TASK0215772

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @dRunDate		DateTime
	Declare	@sRunDate		VarChar(8)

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

	Set @varStoredProc = 'sp_CustomTrackChange_Costco_SAP475'

	Begin Try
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
			Set @drunDate = GetDate()
		End
		Else
		Begin
			Set @drunDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@dRunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build Sent Leaves List
		*************************************************************************/	
		Set  @varLogMsg = 'Build Sent Leaves List'

		Select Distinct KeyField2, Field9
		Into #SentLeaves
		From ArchiveDataIOGenericFMLAHistory H
		Where mapJobID = @intJobID 
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Report Leaves the were shorter than 5 days but are now longer
		*************************************************************************/	
		Set  @varLogMsg = 'Report Leaves the were shorter than 5 days but are now longer'

		Update D
			Set mapActionCode = 'C',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.Field5 = D.Field5
			And D2.Field28 = 1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode Is Null
			And	D.Field28 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Leaves shorter than 5 days
		*************************************************************************/	

		Set  @varLogMsg = 'Error out Leaves shorter than 5 days'

		Update D
			Set mapErrorCode = '95',
				Field50 = @varLogMsg 
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field28 = 1

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Cancelled Leaves that have never been sent
		*************************************************************************/	

		Set  @varLogMsg = 'Error out Cancelled Leaves that have never been sent'

		Update D
			Set mapErrorCode = '95',
				Field50 = @varLogMsg 
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'
			And	D.Field10 = 'CANCELLED'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark records that change to Cancelled as Change
		*************************************************************************/	
		Set  @varLogMsg = 'Mark records that change to Cancelled as Change'

		Update D
			Set mapActionCode = 'C',
				Field5 = D2.Field5,
				Field50 = @varLogMsg /*,
				Field4 = Case When D.Field4 Is Null Then '01' Else D.Field4 End*/
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode Is Null
			And	D.Field10 = 'CANCELLED'
			And D2.Field10 <> 'CANCELLED'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark records that change from Cancelled as Change
		*************************************************************************/	
		Set  @varLogMsg = 'Mark records that change From Cancelled as Change'

		Update D
			Set mapActionCode = 'C',
				Field9 = 'C',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And (D.mapActionCode Is Null or IsNull (D2.mapActionCode,'') = 'T')
			And	D2.Field10 = 'CANCELLED'
			And D.Field10 <> 'CANCELLED'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Reason Code for Maternity that rolls to Bonding
		*************************************************************************/	
		Set  @varLogMsg = 'Set Reason Code for Maternity that rolls to Bonding'

		Update D
			Set Field4 = D2.Field4
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field4 = '02'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
--			And D.mapActionCode In ('N','C')
			And D.Field4 = '01'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Indicator Field
		*************************************************************************/	
		Set  @varLogMsg = 'Set Indicator Field'

		Update D
			Set Field50 = Case
								When D.mapActionCode = 'C' 
									And D.Field5 <> D2.Field5
									And D.Field10 <> 'CANCELLED' 
									And D2.KeyField1 Is Not Null 
								Then 'Set Indicator Field'
						  End,
				Field9 = Case
							When D.mapActionCode = 'N' Then 'C'
							When D.mapActionCode = 'C' And D.Field7 <> D2.Field7 And D.Field10 = 'Cancelled' And D.Field10 = D2.Field10 Then 'U'
							When D.mapActionCode = 'C' And D.Field10 = 'Cancelled' Then 'D'
							When D.mapActionCode = 'C' And S.KeyField2 Is Null Then 'C'
							When D.mapActionCode = 'C' And D.Field5 <> D2.Field5 Then 'C'
							When D.mapActionCode = 'C' And D2.Field30 Is Not Null  Then 'C'
							When D.mapActionCode = 'C' And D2.KeyField1 Is Null Then 'C'
							When D.mapActionCode = 'C' And D2.Field28 = 1 And D.Field28 Is Null Then 'C'
							When D.mapActionCode = 'C' Then 'U'
						 End

		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Left Join #SentLeaves S
			On	S.KeyField2 = D.KeyField2
			And S.Field9 = 'C'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		If a leave is less than 4 days and a prior C row has been sent then send a D row vs a U row
		*************************************************************************/	
		Set  @varLogMsg = 'If a leave is less than 4 days and a prior C row has been sent then send a D row vs a U row'

		Update D
			Set Field9 = 'D'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 = 'U'
			And DateDiff (dd,Cast (Stuff (stuff(Field5,3,0,'/'),6,0,'/') As DateTime),	Cast (Stuff (stuff(Field7,3,0,'/'),6,0,'/') As DateTime)) < 4

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Add Close record for changed Begin Date
		*************************************************************************/	
		Set  @varLogMsg = 'Add Close record for changed Begin Date'

		Update D
			Set Field5 = D2.Field5,
				Field6 = D2.Field6,
				Field7 = D2.Field7,
				Field8 = D2.Field8,
				Field9 = 'D'
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field9 = 'C'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field5 <> D2.Field5
			And D.Field10 <> 'CANCELLED'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Closed Leaves where no previous record has been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Closed Leaves where no previous record has been sent'

		Update D
			Set mapErrorCode = '99',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Left Join #SentLeaves D2
			On	D2.KeyField2 = D.KeyField2
			And D2.Field9 In ('C','U')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode iN ('N','C')
			And (   D.Field7 Is Not Null
				 or D.Field9 = 'D')
			And D2.KeyField2 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out New Takeover Leaves
		*************************************************************************/	
/*
		Set  @varLogMsg = 'Error out New Takeover Leaves'

		Update D
			Set mapErrorCode = '95',
				Field50 = @varLogMsg 
		From DataIOGenericFMLA D
				Where	D.mapJobID = @intJobID
					And D.mapRecordType = 'DT'
					And D.mapDirectionFlag = 0
					And D.mapErrorCode Is Null
					And D.mapActionCode = 'N'
					And Field3 <> Field13

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
		/*************************************************************************
		Set CIMS number to Unum Leave for reopened Takeover Leaves
		*************************************************************************/	
		Set  @varLogMsg = 'Set CIMS number to Unum Leave for reopened Takeover Leaves'

		Update D
			Set Field3 = Field13
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field9 = 'C'
			And Field3 <> Field13
			And Exists (Select *
						From ArchiveDataIOGenericFMLAHistory H
						Where	H.mapJobID = D.mapJobID
							And H.mapRecordType = 'DT'
							And H.mapDirectionFlag = 0
							And H.mapErrorCode Is Null
							And H.mapActionCode In ('C','N')
							And H.KeyField2 = D.KeyField2)


		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Clear new RTW Date on C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Clear new RTW Date on C & D rows'

		Update D
			Set Field27 = D2.Field27, --Case When D.Field7 Is Not Null Then D2.Field27 End,
				Field7 = Null
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 In ('C','D')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set CIMS number to Unum Leave when Unum Leave Number has been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Set CIMS number to Unum Leave when Unum Leave Number has been sent'

		Update D
			Set Field3 = D2.Field3
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field3 = D2.Field13
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field3 <> D.Field13

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
		/*************************************************************************
		Error out U or D rows where no C row has sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out U or D rows where no C row has sent'

		Update D
			Set mapErrorCode = '99',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field9 In ('D','U')
			And Not Exists (Select *
						From ArchiveDataIOGenericFMLAHistory H
						Where	H.mapJobID = D.mapJobID
							And H.mapRecordType = 'DT'
							And H.mapDirectionFlag = 0
							And H.mapErrorCode Is Null
							And H.mapActionCode In ('C','N')
							And H.Field9 = 'C'
							And H.KeyField2 = D.KeyField2)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
		/*************************************************************************
		Error out duplicate Cancelled records
		*************************************************************************/	
		Set  @varLogMsg = 'Error out duplicate Cancelled records'

		Update D
			Set mapErrorCode = '90',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And IsNull (D2.mapErrorCode,'90') = '90'
			And D2.Field9 In ('D','U')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 In ('D','U')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out records where multiple records are for one employee
		*************************************************************************/	
		Set  @varLogMsg = 'Error out records where multiple records are for one employee'

		Update D
			Set mapErrorCode = '90',
				Field30 = '90',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.mapActionCode In ('N','C')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.mapRecordId <> (Select Top 1 D3.mapRecordId
									From DataIOGenericFMLA D3
									Where	D3.mapJobId = D.mapJobId
										And D3.Field2 = D.Field2
										And D3.mapRecordType = 'DT'
										And D3.mapDirectionFlag = 0
										And D3.mapErrorCode Is Null
										And D3.mapActionCode iN ('N','C')
									Order By 
									Case Field9 
										When 'D' Then 1
										When 'C' Then 2
										When 'U' Then 3
									End,
									Cast (D.Field5 As Datetime) Desc)			

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Store Last Sent Indicator
		*************************************************************************/	
		Set  @varLogMsg = 'Store Last Sent Indicator'

		Update D
			Set Field9 = D2.Field9
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	End Try

	Begin Catch
	   Select @varSPName = OBJECT_NAME(@@PROCID)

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

GO

EXEC DBA.STAGETODBO

GO