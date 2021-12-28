Create Procedure stage.sp_Fineos_Tax_Report_Email_Burst
	(
		@intJobID int
	)

As
Begin
/*************************************************************************
Purpose : Returns list of files and Email to addresses for Fineos Tax report
Inputs :
Returns : None
Created : 06-Oct-2021
History :

*************************************************************************/
	Declare	@varSPName		varchar(50)
	Declare @varLogMsg		varchar(500)
	Declare @SafeMode		Int = 1

	Declare @ResSet Table (	EmailTo VarChar (1000),
							FileName Varchar(1000),
							FileCompression Int,
							EmailTypeID Int,
							EmailBcc VarChar (1000),
							EmailSubject VarChar (1000),
							EmailBody VarChar (max),
							Idx VarChar (100))

	Declare @EmailBody_Tier1 Varchar (Max)
	Set @EmailBody_Tier1 = '<html><head><title>Unum Life Insurance of America:  Daily FICA Transfer of Liability Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Daily Original Transactions for the date of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or adjusted. You are responsible for depositing your employer FICA portion. Please refer to IRS Publication 15-A or your tax advisor if you have any questions regarding this responsibility. Our records indicate that Unum will not prepare your W-2 forms to report short term disability payments made to your employees listed above.'
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'

	Declare @EmailBody_Tier2 Varchar (Max)
	Set @EmailBody_Tier2 = '<html><head><title>Unum Life Insurance of America:  Daily FICA Transfer of Liability Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Daily Original Transactions for the date of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or adjusted. You are responsible for depositing your employer FICA portion. Please refer to IRS Publication 15-A or your tax advisor if you have any questions regarding this responsibility. Our records indicate that Unum will prepare your W-2 forms to report short term disability payments made to your employees listed above.'
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'

	Declare @EmailBody_Tier3 Varchar (Max)
	Set @EmailBody_Tier3 = '<html><head><title>Unum Life Insurance of America:  Daily FICA Transfer of Liability Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Daily Adjustment Transactions for the date of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of adjustments to the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or reported. It is your responsibility to determine your reporting requirements on these adjustments on IRS Form(s) 941 or 941-X, and if a W-2 previously provided by you to your employee is required to be adjusted. Adjustment reason codes are (1) OSP = Overpayment of Sick Pay; (2) TAX = Taxability Correction; and (3) ADM = Administrative Adjustment. Please refer to IRS Publication 15 or your tax advisor if you have any questions regarding this responsibility.'
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'

	Declare @EmailBody_Tier4 Varchar (Max)
	Set @EmailBody_Tier4 = '<html><head><title>Unum Life Insurance of America: Quarterly FUTA/SUTA Benefits Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Quarterly Original Transactions for the quarter of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of adjustments to the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or adjusted. You are responsible for depositing your employer FICA portion. Please refer to IRS Publication 15-A or your tax advisor if you have any questions regarding this responsibility. Our records indicate that Unum will not prepare your W-2 forms to report short term disability payments made to your employees listed above.'
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'

	Declare @EmailBody_Tier5 Varchar (Max)
	Set @EmailBody_Tier5 = '<html><head><title>Unum Life Insurance of America: Quarterly FUTA/SUTA Benefits Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Quarterly Original Transactions for the quarter of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or adjusted. You are responsible for depositing your employer FICA portion. Please refer to IRS Publication 15-A or your tax advisor if you have any questions regarding this responsibility. Our records indicate that Unum will prepare your W-2 forms to report short term disability payments made to your employees listed above. '
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'
							
	Declare @EmailBody_Tier6 Varchar (Max)
	Set @EmailBody_Tier6 = '<html><head><title>Unum Life Insurance of America: Quarterly FUTA/SUTA Benefits Report</</title>'
							+ '<style>'
							+ 'p.ft1 {color: #2E2E2E; font-family: Arial; font-size: 18px; font-style: normal; font-weight: 400; line-height: 24px; text-align: left;}'
							+ '</style>'
							+ '</head>'
							+ '<body>'
							+ '<a href="https://www.unum.com"><img src="https://www.unum.com/-/media/28182F1E64B34BBF95998073632865CC" alt="[Unum]" width="184" height="58" /></a>'
							+ '<p class="ft1">'
							+ '<br>'
							+ 'Unum Life Insurance Company of America<br>'
							+ 'Attention: Payroll Department <br>'
							+ '2211 Congress Street<br>'
							+ 'Portland, ME 04122</p>'
							+ '<p  class="ft1">'
							+ 'Attached, please find your report of Policyholder Sick Pay Tax on Quarterly Adjustment Transactions for the quarter of {TransactionDate} for Policy {PolicyNumber} Division {DivisionNumber} {DivisionName}.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America (herein after referred to as Unum) is required to notify you of adjustments to the Employee FICA Tax Withheld for your employee’s short term disability payments (also known as “third party sick pay”) previously made or reported. It is your responsibility to determine your reporting requirements on these adjustments on IRS Form(s) 941 or 941-X, and if a W-2 previously provided by you to your employee is required to be adjusted. Adjustment reason codes are (1) OSP = Overpayment of Sick Pay; (2) TAX = Taxability Correction; and (3) ADM = Administrative Adjustment. Please refer to IRS Publication 15 or your tax advisor if you have any questions regarding this responsibility.'
							+ '<br>'
							+ '<br>'
							+ 'If you have any questions regarding this report, please call 1-800-845-2290 or email <a href="mailto:askunum@unum.com">askunum@unum.com</a> for assistance.'
							+ '<br>'
							+ '<br>'
							+ 'CONFIDENTIALITY NOTICE:  This email is intended only for the Policy Holder listed in the email above. Unless otherwise indicated, it contains information that is confidential, privileged and/or exempt from disclosure under applicable law. If you have received this message in error, please notify <a href="mailto:askunum@unum.com">askunum@unum.com</a> and delete the message. Please do not respond to this message. This email was sent from an unattended mailbox.'
							+ '<br>'
							+ '<br>'
							+ 'Thank you.'
							+ '<br>'
							+ '<br>'
							+ 'Unum Life Insurance Company of America '
							+ '</p>'
							+ '</body>'
							+ '</html>'

	Set @varSPName	= OBJECT_NAME(@@PROCID)

	Begin Try

		Select @SafeMode =	Case 
								When  JR.Value Is Not Null Then 1
								When DatabaseName <> 'MapperP' Then 1
								Else 0
							End
		From	mapJobsRegistry JR
		Left Join mapServerAddresses SA
			On mapServerAddressesID = 1
		Where	JR.mapJobsId = @intJobID
			And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

--Select @SafeMode =	0

		/******************************************************************
		Write Detail
		*******************************************************************/
		Insert Into @ResSet (
			EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody,
			Idx)
		Select Distinct
			D.Field30,
			MFC.FileDirectory + IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + '_' + RTrim (D.Field31) + IsNull(MFC.FileNameSuffix,'') as FileName,
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13 As EmailTypeID,
			JRBCC.Value,
			Case
				When D.Keyfield3 In (1,2,3) Then 'ENCRYPTME Unum Life Insurance of America:  Daily FICA Transfer of Liability Report'
				When D.Keyfield3 In (4,5,6) Then 'ENCRYPTME Unum Life Insurance of America:  Quarterly FICA Transfer of Liability Report'
			End As EmailSubject,
			Case D.Keyfield3
				When 1 Then @EmailBody_Tier1
				When 2 Then @EmailBody_Tier2
				When 3 Then @EmailBody_Tier3
				When 4 Then @EmailBody_Tier4
				When 5 Then @EmailBody_Tier5
				When 6 Then @EmailBody_Tier6
			End As EmailBody,
			D.Field31
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			on MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join DataIOGeneric D
			On	mapJobID = MFC.mapJobsId
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
		Left Join mapJobFileCompressionFileCreator FCFC  
			On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = MFC.mapJobsId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Inner Join mapJobsRegistry JRBCC
			On	JRBCC.mapJobsId = MFC.mapJobsId
			And	JRBCC.KeyValue = 'varEmail_Burst_SendTo_BusinessDL'
		Inner Join mapJobsEmailBodySubjectToMappings EM
			On	EM.mapJobsId= MFC.mapJobsID
		Inner Join mapJobsEmailBody EB
			On	EB.emailBodyId = EM.emailBodyId
		Inner Join mapJobsEmailSubject ES
			On	ES.emailSubjectId = EM.emailSubjectId
		Left Join mapServerAddresses SA
			On	SA.mapServerAddressesID = 10
			And SA.DataBaseName <> 'PRODUCTION'
		Where	MFC.mapJobsID = @intJobID
			And	MFC.mapFileCreatorStandardID IS NULL
			And	MFC.mapFileFormatsID IS NOT NULL
			And	IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And MFC.BurstSP Is Not Null

		/******************************************************************
		Write Detail Missing Division Name
		*******************************************************************/
		Insert Into @ResSet (
			EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody,
			Idx)
		Select Distinct
			JR.Value,
			MFC.FileDirectory +  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + RTrim (D.Field31) + 'Policy Holder Name Not Found'  + ISNULL(MFC.FileNameSuffix,'') as FileName,
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13 As EmailTypeID,
			JRBCC.Value,
			Case
				When D.Keyfield3 In (1,2,3) Then 'ENCRYPTME Unum Life Insurance of America:  Daily FICA Transfer of Liability Report'
				When D.Keyfield3 In (4,5,6) Then 'ENCRYPTME Unum Life Insurance of America:  Quarterly FICA Transfer of Liability Report'
			End As EmailSubject,
			Case D.Keyfield3
				When 1 Then @EmailBody_Tier1
				When 2 Then @EmailBody_Tier2
				When 3 Then @EmailBody_Tier3
				When 4 Then @EmailBody_Tier4
				When 5 Then @EmailBody_Tier5
				When 6 Then @EmailBody_Tier6
			End As EmailBody,
			D.Field31
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			on MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join DataIOGeneric D
			On	mapJobID = MFC.mapJobsId
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
		Left Join mapJobFileCompressionFileCreator FCFC  
			On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = MFC.mapJobsId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Inner Join mapJobsRegistry JRBCC
			On	JRBCC.mapJobsId = MFC.mapJobsId
			And	JRBCC.KeyValue = 'varEmail_Burst_SendTo_BusinessDL'
		Inner Join mapJobsEmailBodySubjectToMappings EM
			On	EM.mapJobsId= MFC.mapJobsID
		Inner Join mapJobsEmailBody EB
			On	EB.emailBodyId = EM.emailBodyId
		Inner Join mapJobsEmailSubject ES
			On	ES.emailSubjectId = EM.emailSubjectId
		Left Join mapServerAddresses SA
			On	SA.mapServerAddressesID = 10
			And SA.DataBaseName <> 'PRODUCTION'
		Where	MFC.mapJobsID = @intJobID
			And	MFC.mapFileCreatorStandardID IS NULL
			And	MFC.mapFileFormatsID IS NOT NULL
			And	IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And IsNull (Field3,'') = ''
			And IsNull (Field31,'') Not Like '%Email Address Not Found%'
			And MFC.BurstSP Is Not Null

		/******************************************************************
		Update Email Address If SafeMode
		*******************************************************************/
		If @SafeMode = 1

		Begin
			Update Res
				Set EmailSubject = Replace(EmailSubject,'ENCRYPTME ','') + ' -- ' + EmailTo,
					EmailTo = JR.Value
			From @ResSet Res
				Inner Join mapJobsRegistry JR
				On	JR.mapJobsId = @intJobID
				And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

			Select  @varLogMsg = 'SAFEMODE - Emails sent to ' + JR.Value
			From mapJobsRegistry JR
			Where JR.mapJobsId = @intJobID
				And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

			Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg

		End

		/******************************************************************
		Update Email Body - {TransactionDate}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{TransactionDate}',IsNull (D.Field32,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx

		/******************************************************************
		Update Email Body - {PolicyNumber}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{PolicyNumber}',IsNull (D.Field1,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx

		/******************************************************************
		Update Email Body - {DivisionNumber}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{DivisionNumber}',IsNull (D.Field2,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx

		/******************************************************************
		Update Email Body - {DivisionName}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{DivisionName}',IsNull (' for ' + D.Field3,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx


		/******************************************************************
		Update Email Body - {RUNDATE}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{RUNDATE}',IsNull (D.Field10,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx

		/******************************************************************
		Update Email Subject Errors
		*******************************************************************/
			Update Res
				Set EmailSubject = Case
--										When D.Field3 Is Null Then 'ERROR: Policy Holder Name Not Found'
										When D.Field30 = JR.Value Then EmailSubject + ' ERROR: Email Address Not Found'
										Else EmailSubject
									End + IsNull (' - ' + dbo.mapProperCase (Left (SA.DataBaseName,3)),'')
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field31 = Res.Idx
			Inner Join mapJobsRegistry JR
				On	JR.mapJobsId = D.mapJobId
				And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
			Left Join mapServerAddresses SA
				On	SA.mapServerAddressesID = 10
				And SA.DataBaseName <> 'PRODUCTION'

		/******************************************************************
		Get Data
		*******************************************************************/
		Select
			Res.EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		From @ResSet Res
		Order By Res.FileName

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + IsNull(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageToDBO
Go