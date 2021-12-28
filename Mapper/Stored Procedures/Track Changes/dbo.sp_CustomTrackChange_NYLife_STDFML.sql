Create Procedure stage.sp_CustomTrackChange_NYLife_STDFML ( 
		@map_client_id Int,
		@map_job_id Int,
		@map_queue_id Int =0,
		@debug BIT =0
	)

As Begin
 
	/******************************************************
	Procedure : Master_Logic

	Purpose : This SP will Execute the track changes logic steps for Job 2966.

	Input parameters : @client_id,@map_job_id ,@map_queue_id, @debug

	Output parameters : None

	Return code : None

	DepEndencies : None

	Revision history :

	Date		Author			Reference	Change Description
	08-Apr-2015	Sean Macklin	QC#			Initial version

	*******************************************************/
			
	Declare @error_number Int
	Declare @log_message VarChar(2000)
	Declare @error_message VarChar(2000)
	Declare @sp_name VarChar(100)

	Declare @reg_value VarChar(200)
	Declare @run_Date Date

	SELECT @sp_name = OBJECT_NAME(@@PROCID)

	Begin Try

		/******************************************************************
		 Set Run Date
		*******************************************************************/
		Set @log_message = 'Set Run Date'

		Exec sp_mapGetDBRegValue @map_client_id, @map_job_id, 'JobRunDate', @reg_value Output

		If (@reg_value Is Null OR IsDate(@reg_value) = 0)
		Begin
			Set @run_Date = Convert (VarChar(10),GetDate(),112)
		End
		Else
		Begin
			Set @run_Date = Convert(DateTime, @reg_value)
		End

		Set @reg_value = Null

		Set @log_message = @log_message + ' - ' + Cast(@run_Date As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Update ZG Date to last sent ZI Date
		*******************************************************************/
		Set @log_message = 'Update ZG Date to last sent ZI Date'

		Update D
			Set mapActionCode = Case When IsNull (OZI.Field8,AZI.Field8) <> AZG.Field8 Then 'C' Else '' End,
				D.Field8 = IsNull (OZI.Field8,AZI.Field8)
		From Out_cra_stdfml_generic D
		Inner Join transf_cra_stdfml_claim CL
			On	CL.mapJobId = D.mapJobId
			And	CL.ClaimId = D.KeyField1
		Inner Join Archive_cra_stdfml_generic AZG
			On	AZG.mapJobID = D.mapJobID
			And AZG.KeyField1 = D.KeyField1
			And AZG.KeyField2 = D.KeyField2
			And AZG.KeyField3 = D.KeyField3
		Left Join Archive_cra_stdfml_generic AZI
			On	AZI.mapJobID = D.mapJobID
			And AZI.KeyField1 = D.KeyField1
			And AZI.KeyField2 = 'ZI'
			And AZI.KeyField3 = '09'
			And Cast (Stuff (Stuff (AZI.Field8,3,0,'/'),6,0,'/') As DateTime) < CL.DisabilityCertifyEndDate
		Left Join Out_cra_stdfml_generic OZI
			On	OZI.mapJobID = D.mapJobID
			And OZI.KeyField1 = D.KeyField1
			And OZI.KeyField2 = 'ZI'
			And OZI.KeyField3 = '09'
			And OZI.mapActionCode In ('N','C')
			And Cast (Stuff (Stuff (OZI.Field8,3,0,'/'),6,0,'/') As DateTime) < CL.DisabilityCertifyEndDate
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.KeyField2 = 'ZG'
			And D.Field7 = (Select Max (D2.Field7) From Out_cra_stdfml_generic D2
							Where	D2.mapJobID = D.mapJobID 
								And D2.mapRecordType = 'D'
								And D2.mapErrorCode IS NULL
								And D2.KeyField1 = D.KeyField1
								And D2.KeyField2 = D.KeyField2)
			And (	AZI.KeyField1 Is Not Null
				 or OZI.KeyField1 Is Not Null)
			And D.Field8 <> IsNull (OZI.Field8,AZI.Field8)
			And Cast (Stuff (Stuff (IsNull (OZI.Field8,AZI.Field8),3,0,'/'),6,0,'/') As DateTime) < CL.DisabilityCertifyEndDate
			And Not Exists (Select * From transf_cra_stdfml_comp_payee CP Where	CP.mapJobID = @map_job_id And CP.ClaimId = D.KeyField1 And CP.ComponentCode = 'RBB')

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

/*
		/******************************************************************
		 Error out ZI03 records where ZG12 record is to be sent
		*******************************************************************/
		Set @log_message = 'Error out ZI03 records where ZG12 record is to be sent'

		Update D
			Set mapErrorCode = '91'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZG'
			And D2.KeyField3 = '12'
			And D2.mapRecordType = 'D'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
			And cast(D2.Field10 as date) >='01/01/2013'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZI'
			And D.KeyField3 = '03'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
*/

/*
		/******************************************************************
		 Set ZG12 Date to ZI09 Date if on same file
		*******************************************************************/
		Set @log_message = 'Set ZG12 Date to ZI09 Date if on same file'

		Update D
			Set mapActionCode = Case When OZI.Field8 <> AZG.Field8 Then 'C' Else D.mapActionCode End,
				D.Field8 = OZI.Field8
		From Out_cra_stdfml_generic D
		Inner Join transf_cra_stdfml_Event Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EventId = D.KeyField1
		Left Join Archive_cra_stdfml_generic AZG
			On	AZG.mapJobID = D.mapJobID
			And AZG.KeyField1 = D.KeyField1
			And AZG.KeyField2 = D.KeyField2
			And AZG.KeyField3 = D.KeyField3
		Inner Join Out_cra_stdfml_generic OZI
			On	OZI.mapJobID = D.mapJobID
			And OZI.Field3 = D.Field3
			And OZI.KeyField2 = 'ZI'
			And OZI.KeyField3 = '09'
			And OZI.mapActionCode In ('N','C')
		Inner Join transf_cra_stdfml_claim CLO
			On	CLO.mapJobID = OZI.mapJobId
			And CLO.ClaimID  = OZI.KeyField1
			And Abs (DateDiff (dd,CLO.LastWorkDate,Ev.LastWorkDate)) <= 7
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.KeyField2 = 'ZG'
			And D.KeyField3 = '12'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message
*/
		/******************************************************************
		 Error out ZI09 record if on same file as ZG12
		*******************************************************************/
		Set @log_message = 'Error out ZI09 record if on same file as ZG12'

		Update D
			Set mapErrorCode = 99
		From Out_cra_stdfml_generic D
		Inner Join transf_cra_stdfml_claim CLO
			On	CLO.mapJobID = D.mapJobId
			And CLO.ClaimID  =   D.KeyField1
		Inner Join Out_cra_stdfml_generic OZI
			On	OZI.mapJobID = D.mapJobID
			And OZI.Field3 = D.Field3
			And OZI.KeyField2 = 'ZG'
			And OZI.KeyField3 = '12'
			And OZI.mapActionCode In ('N','C')
		Inner Join transf_cra_stdfml_Event Ev
			On	Ev.mapJobId = OZI.mapJobId
			And	Ev.EventId = OZI.KeyField1
			And Abs (DateDiff (dd,CLO.LastWorkDate,Ev.LastWorkDate)) <= 7
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.KeyField2 = 'ZI'
			And D.KeyField3 = '09'
			And D.mapActionCode In ('N','C')

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZG records where later date was sent
		*******************************************************************/
		Set @log_message = 'Error out ZG records where later date was sent'

		Update D
			Set mapErrorCode = '95',
				D.Field8 = AZG.Field8
		From Out_cra_stdfml_generic D
		Inner Join Archive_cra_stdfml_generic AZG
			On	AZG.mapJobID = D.mapJobID
			And AZG.KeyField1 = D.KeyField1
			And AZG.KeyField2 = D.KeyField2
			And AZG.KeyField3 = D.KeyField3
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode = 'C'
			And D.KeyField2 = 'ZG'
			And Cast (Stuff (Stuff (AZG.Field8,3,0,'/'),6,0,'/') As DateTime) > Cast (Stuff (Stuff (D.Field8,3,0,'/'),6,0,'/') As DateTime)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZJ records where ZG record is to be sent
		*******************************************************************/
		Set @log_message = 'Error out ZJ records where ZG record is to be sent'

		Update D
			Set mapErrorCode = '91'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZG'
			And D2.mapRecordType = 'D'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
			And cast(D2.Field10 as date) >='01/01/2013'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZJ'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZH records where ZI record is to be sent
		*******************************************************************/
		Set @log_message = 'Error out ZH records where ZI record is to be sent'

		Update D
			Set mapErrorCode = '91'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZI'
			And D2.mapRecordType = 'D'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
			And cast(D2.Field10 as date) >='01/01/2013'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZH'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out Leave ZI records where Claim ZJ record is sent
		*******************************************************************/
		Set @log_message = 'Error out Leave ZI records where Claim ZI record is sent'

		Update D
			Set mapErrorCode = '88'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZI'
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
			And D2.mapErrorCode = '89'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZI'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message


		/******************************************************************
		 Update Sent Date to last Sent Date for unchanged records
		*******************************************************************/
		Set @log_message = 'Update Sent Date to last Sent Date for unchanged records'

		Update D
			Set D.Field20 = A.Field20
		From Out_cra_stdfml_generic D
		Inner Join Archive_cra_stdfml_generic A
			On	A.mapJobID = D.mapJobID
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And IsNull (D.mapActionCode,'T') = 'T'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZG records where previous record was the same
		*******************************************************************/
		Set @log_message = 'Error out ZG records where previous record was the same'

		Update D
			Set mapErrorCode = '94',
				D.Field8 = AZG.Field8
		From Out_cra_stdfml_generic D
		Inner Join Archive_cra_stdfml_generic AZG
			On	AZG.mapJobID = D.mapJobID
			And AZG.KeyField1 = D.KeyField1
			And AZG.KeyField2 = D.KeyField2
			And AZG.KeyField3 = D.KeyField3
			And AZG.Field20 = (Select max (A.Field20) From Archive_cra_stdfml_generic A Where A.mapJobID = AZG.mapJobID And A.KeyField1 = AZG.KeyField1)
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode = 'C'
			And D.KeyField2 = 'ZG'
			And D.KeyField3 In ('05','06')
			And Not Exists (Select *
							From Archive_cra_stdfml_generic AZG2
							Where AZG2.mapJobID = D.mapJobID
							And AZG2.KeyField1 = D.KeyField1
							And (AZG2.KeyField2 <> D.KeyField2 or AZG2.KeyField3 <> D.KeyField3)
							And AZG2.Field20 = (Select max (A.Field20) From Archive_cra_stdfml_generic A Where A.mapJobID = AZG2.mapJobID And A.KeyField1 = AZG2.KeyField1))
			And Not Exists (Select *
							From Out_cra_stdfml_generic Out2
							Where Out2.mapJobID = D.mapJobID
							And Out2.mapRecordType = 'D'
							And Out2.mapErrorCode IS NULL
							And Out2.mapActionCode = 'C'
							And Out2.KeyField1 = D.KeyField1
							And (Out2.KeyField2 <> D.KeyField2 or Out2.KeyField3 <> D.KeyField3))

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZH records where previous record was ZJ
		*******************************************************************/
		Set @log_message = 'Error out ZH records where previous record was Not ZG'

		Update D
			Set mapErrorCode = '93'
		From Out_cra_stdfml_generic D
		Left Join Archive_cra_stdfml_generic A
			On	A.mapJobID = D.mapJobID
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = 'ZG'
			And A.mapRecordType = 'D'
			And cast(A.Field10 as date) >='01/01/2013'
			And A.Field20 = (Select max (A2.Field20) From Archive_cra_stdfml_generic A2 Where A2.mapJobID = A.mapJobID And A2.KeyField1 = A.KeyField1)
		Left Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZG'
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZH'
			And A.mapRecordID Is Null
			And D2.mapRecordID Is Null

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out ZJ records where previous record was Not ZI
		*******************************************************************/
		Set @log_message = 'Error out ZJ records where previous record was Not ZI'

		Update D
			Set mapErrorCode = '93'
		From Out_cra_stdfml_generic D
		Left Join Archive_cra_stdfml_generic A
			On	A.mapJobID = D.mapJobID
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = 'ZI'
			And A.mapRecordType = 'D'
			And cast(A.Field10 as date) >='01/01/2013'
			And A.Field20 = (Select max (A2.Field20) From Archive_cra_stdfml_generic A2 Where A2.mapJobID = A.mapJobID And A2.KeyField1 = A.KeyField1)
		Left Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'ZI'
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZJ'
			And A.mapRecordID Is Null
			And D2.mapRecordID Is Null

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out Leave ZJ records where Claim ZJ record was sent
		*******************************************************************/
		Set @log_message = 'Error out Leave ZJ records where Claim ZH or ZJ record was sent'

		Update D
			Set mapErrorCode = '89'
		From Out_cra_stdfml_generic D
		Inner Join transf_cra_stdfml_event_claim STD
			On STD.mapjobid = D.mapJobId
			And STD.EventId = D.KeyField1
		Left Join Archive_cra_stdfml_generic A
			On	A.mapJobID = D.mapJobID
			And A.KeyField1 = STD.ClaimID
			And A.KeyField2 In ('ZH','ZJ')
			And A.mapRecordType = 'D'
			And cast(A.Field10 as date) >='01/01/2013'
			And A.Field8 = D.Field8
		Left Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = STD.ClaimId
			And D2.KeyField2 In ('ZH','ZJ')
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
			And D2.mapErrorCode IS NULL
			And D2.mapActionCode In ('N','C')
			And D2.Field8 = D.Field8
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZJ'
			And (	A.KeyField1 Is Not Null
				 or D2.KeyField1 Is Not Null)

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out Leave ZI records where Claim ZJ record was sent
		*******************************************************************/
		Set @log_message = 'Error out Leave ZI records where Claim ZH or ZJ record was sent'

		Update D
			Set mapErrorCode = '89'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 In ('ZH','ZJ')
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
			And D2.mapErrorCode = '89'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZI'

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Error out Leave ZG 10 records where ZG 12 record was sent
		*******************************************************************/
		Set @log_message = 'Error out Leave ZG 10 records where ZG 12 record was sent'

		Update D
			Set mapErrorCode = '89'
		From Out_cra_stdfml_generic D
		Inner Join Out_cra_stdfml_generic D2
			On	D2.mapJobID = D.mapJobID
			And D2.Field3 = D.Field3
			And D2.KeyField2 = 'ZG'
			And D2.KeyField3 = '12'
			And D2.mapRecordType = 'D'
			And cast(D2.Field10 as date) >='01/01/2013'
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode IS NULL
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'ZG'
			And D.KeyField3 = '10'
			And D.mapRecordType = 'D'
			And Cast (Stuff (Stuff (D.Field8,3,0,'/'),6,0,'/') As DateTime) >= Cast (Stuff (Stuff (D2.Field8,3,0,'/'),6,0,'/') As DateTime) 

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

		/******************************************************************
		 Update Sent Date to last Sent Date for error records
		*******************************************************************/
		Set @log_message = 'Update Sent Date to last Sent Date for error records'

		Update D
			Set D.Field20 = A.Field20
		From Out_cra_stdfml_generic D
		Left Join Archive_cra_stdfml_generic A
			On	A.mapJobID = D.mapJobID
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @map_job_id
			And D.mapRecordType = 'D'
			And D.mapErrorCode Is Not Null

		Set @log_message = @log_message + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message

	End Try 
	 
	Begin Catch
	 
		 -- Store the Error Message in the var 
		 Select @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar) 

		 /************************************************************************* 
		 Log Error And Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0 

		 RAISERROR(@error_message, 16, 1) 

	End Catch

End

go
dba.stagetodbo
go
