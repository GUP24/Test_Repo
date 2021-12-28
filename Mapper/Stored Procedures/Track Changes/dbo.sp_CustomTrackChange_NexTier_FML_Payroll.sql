Create Procedure stage.sp_CustomTrackChange_NexTier_FML_Payroll (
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

		Set @varSPName	= OBJECT_NAME(@@PROCID)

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
		Build Last Sent Records
		*************************************************************************/	
		Set  @varLogMsg = 'Build Last Sent Records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapErrorCode,
			H.mapJobRunLogId,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapDirectionFlag = 0
			And H.mapRecordType = 'DT'
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.KeyField3 Not Like '%Canc%'
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)


		/*************************************************************************
		Create Cancel Row for rows that drop from archive
		*************************************************************************/	
		Set  @varLogMsg = 'Create Cancel Row for rows that drop from archive'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null,
				Field12 = 'Cancelled',
				Field8 =	IsNull (Rtrim (D.Field9),'') + '/'
							+ IsNull (Rtrim (D.Field10),'') + '/'
							+ IsNull (Rtrim (D.Field11),'') + '/'
							+ IsNull (Rtrim (D.Field12),'') + '/'
							+ IsNull (Rtrim ('Cancelled'),'') + '/'
							+ IsNull (Rtrim (D.Field14),'')
		From DataioGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.KeyField2 = D.KeyField2
			And	LS.KeyField3 = D.KeyField3
			And LS.Field12 <> 'Cancelled'
		Where	D.mapJobID = @intJobID
			And D.mapActionCode = 'T'

		/*************************************************************************
		Error out Claims that change from Approved to Pending
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Claims that change from Approved to Pending'

		Update D
			Set mapErrorCode = 98,
				Field50 = IsNUll(D.Field50,'') + ';' + @varLogMsg
		From DataioGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.KeyField2 = D.KeyField2
			And	LS.KeyField3 = D.KeyField3
			And LS.Field12 = 'Approved'
		Where	D.mapJobID = @intJobID
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field5 In ('9012','9013')
			And D.Field12 = 'Pending'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Denied / Closed Claims with no prior row sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Denied/ Closed Claims with no prior row sent'

		Update D
			Set mapErrorCode = 98,
				Field50 = IsNUll(D.Field50,'') + ';' + @varLogMsg
		From DataioGenericFMLA D
		Left Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.KeyField2 = D.KeyField2
			And	LS.KeyField3 = replace(D.KeyField3,'Canc','')
			And LS.Field12 In ('Pending','Approved')

		Left Join ( Select KeyField1, KeyField2, Field9 from DataioGenericFMLA T1 Where mapJobId = @intJobID and Field12 <> 'Closed' and KeyField3 = '9013') T2 
		On D.KeyField1 = T2.KeyField1
		and D.KeyField2 = T2.KeyField2

		Where	D.mapJobID = @intJobID
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
--			And D.Field5 In ('9012','9013','9014')
			And D.Field5 In ('9012','9013')
			And D.Field12 In ('Cancelled','Closed')
-- 			And D.Field12 In ('Denied','Cancelled','Closed')
			And Ls.Keyfield1 Is Null
			And T2.Keyfield1 Is Null


		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Unsent non-Approved INT rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Unsent non-Approved INT rows'

		Update D
			Set mapErrorCode = 90,
				Field50 = IsNUll(D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On A.mapJobId = D.mapJobId
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode Is Null
			And A.mapActionCode In ('N','C')
			And A.Field12 = 'Approved'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field12 <> 'Approved'
			And D.Field13 = 'Intermittent'
			And D.Field5 = '9014'
			And A.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Pay rows that change to Pending
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Pay rows that change to Pending'

		Update D
			Set mapErrorCode = 90,
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On A.mapJobId = D.mapJobId
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode Is Null
			And A.mapActionCode In ('N','C')
			And A.Field12 = 'Approved'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field12 <> 'Approved'
			And D.Field13 = 'Intermittent'
			And D.Field5 = '9014'
			And A.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		File should pull data with a Start Date equal to or after 1/1/2021 
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Claims with Start Date prior to 1/1/2021'

		Update D
			Set mapErrorCode = 91,
				Field50 = IsNUll(D.Field50,'') + ';' + @varLogMsg
		From DataioGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And Cast(D.Field6 as Date) < '2021-01-01'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update Sent Date
		*************************************************************************/	
		Set  @varLogMsg = 'Update Sent Date'

		Update D
			Set Field15 = @sRunDate
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.mapErrorCode Is Null
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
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
Go

Exec DBA.STAGETODBO
Go