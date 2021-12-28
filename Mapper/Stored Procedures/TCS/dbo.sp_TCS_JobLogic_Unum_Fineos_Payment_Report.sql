Create Procedure stage.sp_TCS_JobLogic_Unum_Fineos_Payment_Report (	@intClientID as int,
																	@intJobID as int,
																	@intSystemID as int,
																	@intJobRunLogID as int,
																	@intTestMode as int,
																	@intAuditMode as int,
																	@intTrackChanges as int)


As
Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for Unum Group Payroll

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors :Sean Macklin

	History :

	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate VarChar (8)
	Declare @key varchar(30)
	Declare @intArchiveLoadLogID int
	Declare @count int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 20015
	Set @intJobID = 1766
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/


	Set @varStoredProc = object_name(@@procid)

	Begin Try

		/******************************************************************
		Detail Mapping - Payment Detail
		*******************************************************************/
		Set @varLogMsg = 'Detail Mapping - Payment Detail'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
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
			Field14,
			Field15)
		Select Distinct
			@intJobID,																	-- mapJobID
			@intJobRunLogID,															-- mapJobRunLogID
			0,																			-- mapDirectionFlag
			@intSystemID,																-- mapSystemID
			@intClientID,																-- mapClientID
			'DT',																		-- mapRecordType
			Null,																		-- mapActionCode
			Null,																		-- mapErrorCode
			RTrim (PD.ClaimID),															-- KeyField1
			Convert (Varchar,PD.PaymentProcessDate,106),								-- KeyField2
			Convert (Varchar,PD.BeginDate,106) + Convert (Varchar,PD.EndDate,106),		-- KeyField2
			RTrim (PD.ClaimID),
			Rtrim (PD.EEID),
			Rtrim (PD.FirstName),
			Rtrim (PD.MiddleName),
			Rtrim (PD.LastName),
			Convert (Varchar,PD.CertifyThruDate,106),
			Convert (Varchar,PD.DisabilityDate,106),
			Convert (Varchar,PD.PaymentProcessDate,106),
			Convert (Varchar,PD.BeginDate,106),
			Convert (Varchar,PD.EndDate,106),
			PD.Amount,
			Rtrim (PD.PaymentComponent),
			Rtrim (PD.PaymentCategory),
			Rtrim (PD.PaymentType),
			Rtrim (PD.PaymentMethod)
		From FineosPaymentDetail PD
		Where mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************
		Detail Mapping - Payment Allocations
		*******************************************************************/
		Set @varLogMsg = 'Detail Mapping - Payment Allocations'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8)
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'PA',																				-- mapRecordType
			Null,																				-- mapActionCode
			Null,																				-- mapErrorCode
			RTrim (PA.ClaimID),																	-- KeyField1
			Convert (Varchar,PA.BeginDate,106) + Convert (Varchar,PA.EndDate,106),				-- KeyField2
			Convert (Varchar,PA.PeriodStartDate,106) + Convert (Varchar,PA.PeriodEndDate,106),	-- KeyField2
			RTrim (PA.ClaimID),
			Rtrim (PA.EEID),
			Convert (Varchar,PA.BeginDate,106),
			Convert (Varchar,PA.EndDate,106),
			PA.Amount,
			PA.NetAmount,
			Convert (Varchar,PA.PeriodStartDate,106),
			Convert (Varchar,PA.PeriodEndDate,106)
		From FineosPaymentAllocation PA
		Where mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.stagetodbo
Go