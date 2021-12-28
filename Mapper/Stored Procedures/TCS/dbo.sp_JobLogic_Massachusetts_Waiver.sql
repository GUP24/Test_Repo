Create Procedure stage.sp_JobLogic_Massachusetts_Waiver (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As
Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Commonwealth of Massachusetts Waiver of Premium for Employees approved for LTD File

Inputs : ClientID
JobID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin 15-Sep-2014 QC# 195399

History : 

Notes :

*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate DateTime
	Declare @NextMonday DateTime
	Declare @PeriodStartDate DateTime
	Declare @PeriodEndDate DateTime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 22054
	SET @intJobID = 3529
	Set @intSystemID = 3
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varStoredProc = 'sp_JobLogic_Massachusetts_Waiver'

	Begin Try
	/******************************************************************
	Set Run Date, Pay Period Begin Date & Pay Period End Dates
	*******************************************************************/
		Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates'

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

		Set @PeriodStartDate = DATEADD(mm, DATEDIFF(m,0,@RunDate) - 1,0)
		Set @PeriodEndDate = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@RunDate),0))

		/*******************************************************************************************
		LTD Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'LTD Detail Mapping'

		Insert Into DataIOGenericBAS (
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
			Field11)
		Select Distinct
			@intJobID,															-- mapJobID
			@intJobRunLogID,													-- mapJobRunLogID
			0, 																	-- mapDirectionFlag
			@intSystemID, 														-- mapSystemID
			@intClientID, 														-- mapClientID
			'DT',																-- mapRecordType
			NULL,																-- mapActionCode
			NULL,																-- mapErrorCode
			CL.ClaimId, 														-- KeyField1
			CL.ClaimID, 														-- KeyField2
			CL.ClaimID, 														-- KeyField3
			RTrim (Me.NameLast) + ', ' + Me.NameFirst,							-- Claimant_Name
			ME.SSN,																-- SSN
			Convert (Char(10),CLI.DisabilityBeginDate, 101),					-- Disability_Date
			Convert (Char(10),CP.MinClaimPaymentRecordCreateTimestamp, 101),	-- First_Payment_Date
			Case
				When CS.ClaimStatusReasonCode = 'RECUR' Then Convert (Char(10),CS.ClaimStatusEffectiveDate, 101)
				Else Convert (Char(10),DateAdd (dd,1,IsNull (LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate)), 101)
			End,																-- Waiver_Approval_Date
			Case
				When	M.OCICurrentStatus = 'Closed'
					And	Convert (VarChar,CS.ClaimStatusEffectiveDate,112) <= Convert (Varchar,@PeriodEndDate,112)
					And	Convert (VarChar,CP.MaxClaimPaymentRecordCreateTimestamp,112) <= Convert (Varchar,@PeriodEndDate,112)
				Then Convert (Char(10),CS.ClaimStatusEffectiveDate, 101)
			End,																	-- Waiver_Closure_Date,
			'',																	-- Reopen or Recurrent Date
			M.OCICurrentStatus,													-- Current_Status
			M.OCIStatusReason,													-- Status_Reason
			'',																	-- Change_Indicator
			Case
				When	CS.ClaimStatusReasonCode = 'RECUR'
					And CPD.ClaimID Is Not Null  Then Convert (VarChar,CP.MaxClaimPaymentRecordCreateTimestamp,101)
			End
		From DataIOClaim CL
		Inner Join DataIOMember Me
			On	Me.mapJobId = CL.mapJobId
			And	ME.MemberId = CL.MemberID
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOClaimStatus CS              
			On	CL.SubscriberID = CS.SubscriberID              
			And CL.ClaimID = CS.ClaimID              
			And CL.mapJobID = CS.mapJobID              
		Inner Join carOCIBASClaimStatusMapping M              
			On	M.BASEventCode = CS.ClaimStatusEventCode              
			And M.BASTypeCode = CS.ClaimStatusTypeCode              
			And M.BASReasonCode = CS.ClaimStatusReasonCode 
		Left Join (Select
						ClaimId,
						Min (ClaimPaymentRecordCreateTimestamp) As MinClaimPaymentRecordCreateTimestamp,
						Max (ClaimPaymentRecordCreateTimestamp) As MaxClaimPaymentRecordCreateTimestamp
					From DataIOClaimPayment
					Where mapJobID = @intJobID
					Group By ClaimID) CP
			On	CP.ClaimID = CL.ClaimId 
		Inner Join DataIOLTDClaimCoverage LTD
			On	LTD.mapJobId = CL.mapJobId
			And LTD.ClaimId = CL.ClaimId
		Left Outer Join DataIOClaimPaymentDetail CPD
			On	CPD.mapjobid = CL.mapJobID
			And CPD.ClaimID = CL.ClaimID
			And CPD.ComponentCode = 'NPP'
			And Convert (Varchar,CPD.BeginDate,112) >= Convert (Varchar,@PeriodEndDate,112)
		Where	 CL.mapjobId = @intJobID
			And (CP.ClaimID Is not Null or CS.ClaimStatusTypeCode = 'PAYINP')
			And Case
				When	M.OCICurrentStatus = 'Closed'
					And	Convert (VarChar,CS.ClaimStatusEffectiveDate,112) <= Convert (Varchar,@PeriodEndDate,112)
					And	Convert (VarChar,CP.MaxClaimPaymentRecordCreateTimestamp,112) <= Convert (Varchar,@PeriodEndDate,112)
				Then Convert (Char(10),CS.ClaimStatusEffectiveDate, 112)
				Else Convert (Varchar,@PeriodEndDate,112)
			End <= Convert (Varchar,@PeriodEndDate,112)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		--Get the SP Name From the SysObjects Table
		Select @varSPName = Name From SysObjects Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0

		RaisError(@varMessage, 16, 1)
	End Catch

End
Go

EXEC DBA.STAGETODBO
Go