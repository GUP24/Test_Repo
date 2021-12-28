Create Procedure stage.sp_JobLogic_Fineos_FUTA_SUTA_Report
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Costco

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	24-Jan-2018 TASK0215772

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varSPName				varchar(50)
	Declare @varLogMsg				varchar(500)

	Declare @vcRegValue				varchar(255)  
	
	Declare @dRunDate Date
	Declare @EmailBody Varchar (Max)

	Set @EmailBody = '<html><head><title>Unum Life Insurance of America: Quarterly FUTA/SUTA Benefits Report</</title>'
	Set @EmailBody = @EmailBody + '<style>'
	Set @EmailBody = @EmailBody + 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
	Set @EmailBody = @EmailBody + '</style>'
	Set @EmailBody = @EmailBody + '</head>'
	Set @EmailBody = @EmailBody + '<body>'
	Set @EmailBody = @EmailBody + '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
	Set @EmailBody = @EmailBody + '<p class="ft1">'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + 'Unum Life Insurance Company of America<br>'
	Set @EmailBody = @EmailBody + 'Attention: Payroll Department <br>'
	Set @EmailBody = @EmailBody + '2211 Congress Street<br>'
	Set @EmailBody = @EmailBody + 'Portland, ME 04122</p>'
	Set @EmailBody = @EmailBody + '<p  class="ft1">'
	Set @EmailBody = @EmailBody + 'Attached, please find your quarterly report of FUTA taxable sick-pay benefits for the quarter of {QUARTER} for policy {POLICY}, division {DIVISION}, for {DIVISIONNAME}. You may be required to pay state and/or federal unemployment taxes on the Claimants listed in the attached report, if the Claimant has not earned the maximum salary subject to FUTA/SUTA. Please provide this report to your payroll department or payroll vendor.'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox. This report was generated on {RUNDATE}. '
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + 'Thank you.'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + '<br>'
	Set @EmailBody = @EmailBody + 'Unum Life Insurance Company of America '
	Set @EmailBody = @EmailBody + '</p>'
	Set @EmailBody = @EmailBody + '</body>'
	Set @EmailBody = @EmailBody + '</html>'

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		Set		@intJobID 			= 2678
		Set		@intJobRunLogID		= -1
		Set		@intTestMode 		= 1
		Set		@intAuditMode		= 0
		Set		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)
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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (Date, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8),@dRunDate,112) 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail
		*******************************************************************/
		Set @varLogMsg = 'Write Detail'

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
			Field13,
			Field14)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Rep.PolicyDiv,																											-- KeyField1
			Rep.PayeeTaxIdentifier,																									-- KeyField2
			Cast (Rep.ReportYear As VarChar) + '-' + Cast (Rep.ReportQuarter As VarChar),											-- KeyField3
			Right ('00000000' + Rep.PolicyNumber,8),																				-- POL NO
			Right ('0000' + Rep.DivisionID,4),																						-- DIV NO
			Replace (Div.PolicyDivisionName,',',' '),																				-- POL HLR NAME
			Case Rep.ReportQuarter
				When 1 Then '01/01/' + Right (Rep.ReportYear,2) + ' - ' + '03/31/' + Right (Rep.ReportYear,2)
				When 2 Then '04/01/' + Right (Rep.ReportYear,2) + ' - ' + '06/30/' + Right (Rep.ReportYear,2)
				When 3 Then '07/01/' + Right (Rep.ReportYear,2) + ' - ' + '09/30/' + Right (Rep.ReportYear,2)
				When 4 Then '10/01/' + Right (Rep.ReportYear,2) + ' - ' + '12/31/' + Right (Rep.ReportYear,2)
			End,																													-- TXN QUARTER
			Rep.ReportYear,																											-- TXN YR
--			'*****' + Right (PayeeTaxIdentifier,4),																					-- CLMT SSN
			Rep.PayeeTaxIdentifier,																									-- CLMT SSN
			Rep.PayeeFirstName,																										-- CLMT FNAME
			Rep.PayeeLastnNme,																										-- CLMT LNAME
			Rep.TaxableWage,																										-- FUTA/SUTA WAGE
			Convert (VarChar,@dRunDate, 1),																							-- RPT GEN DATE
			Case 
				When dbo.mapValidEmail (Rep.EmailAddress) <> 1 Then JR.Value
				Else Rep.EmailAddress
			End,																													-- Email To
			Case 
				When dbo.mapValidEmail (Rep.EmailAddress) <> 1 Then Rep.PolicyDiv + 'Email Address Not Found'
				Else Rep.PolicyDiv
			End																														-- FileName
		From FutaSutaReport Rep
		Left Join FutaSutaReportDivisionName Div
			On	Div.mapJobId = Rep.mapJobId 
			And	Div.PolicyDiv = Rep.PolicyDiv
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = Rep.mapJobId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Where
				Rep.mapJobId = @intJobID
			And FICAMatch = 1
			And Rep.ReportQuarter = DatePart (Quarter,@dRunDate)
			And Rep.ReportYear = DatePart (Year,@dRunDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageTodbo
Go
