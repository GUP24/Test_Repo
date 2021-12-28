Create Procedure stage.sp_get_EmailList_Burst_MSKCC_Push
	(
		@intJobID int
	)

As
Begin


	DECLARE @varMessage  varchar(255)    
	DECLARE @varSPName  varchar(50)    
	Declare @vcRegValue    varchar(255)   
	Declare @intJobRunLogID as int
	Declare @SAFEMODE as bit = 1
	Declare @ProdEnviorment as bit = 0
	Declare @SAFEMODE_SendTo as varchar(8000)
	Declare @BusinessDL_SendTo as varchar(8000) 
	Declare @BCC_BusinessDL_SendTo as varchar(8000) 
	declare @DatabaseName varchar(255)

	
	select @SAFEMODE_SendTo = value 
	from mapJobsRegistry 
	where Keyvalue = 'varEmail_Burst_SendTo_SAFEMODE' 
	and mapJobsID = @intJobID

	select @BusinessDL_SendTo = value 
	from mapJobsRegistry 
	where Keyvalue = 'varEmail_Burst_SendTo_BusinessDL' 
	and mapJobsID = @intJobID

	select @DatabaseName = DatabaseName 
	from mapServerAddresses 
	where mapServerAddressesID = 1
	
	if @DatabaseName = 'MapperP'
		Set @ProdEnviorment = 1
	Else 
		Set @ProdEnviorment = 0
 
	if @ProdEnviorment = 1 and  isnull(@SAFEMODE_SendTo,'') = ''
		Set @SAFEMODE = 0
	Else 
		Set @SAFEMODE = 1


	/******************************************************************  
	Check Enviorment and SafeMode Settings
	Note: Jobs Registry Key (varEmail_Burst_SendTo_BusinessDL) is used as the SendTo When the PA email is invalid 
	*******************************************************************/  
	if [DBO].[mapIsValidEmails](@BusinessDL_SendTo) = 0 
	Begin

		SELECT	@varSPName  = OBJECT_NAME(@@PROCID)   
		SELECT	@varMessage = 'Error BusinessDL invalid email format: ' + Cast(isnull(@BusinessDL_SendTo,'') as varchar)   
		SET		@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

	/******************************************************************  
	Check Enviorment and SafeMode Settings
	Note: Jobs Registry Key (varEmail_Burst_SendTo_SAFEMODE) is used as the SendTo,
	When running in Sub Production Enviorments, So that testing can be done.  
	*******************************************************************/  
	if @SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 0 
	Begin

		SELECT	@varSPName  = OBJECT_NAME(@@PROCID)   

		SELECT	@varMessage = 'Error SendTo_SAFEMODE invalid email format:
			' + Cast(isnull(@SAFEMODE_SendTo,'') as varchar)   
		
		SET		@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

	Set @varMessage = 

		'Safe Mode Settings:(ProdEnv,SafeMode,@SAFEMODE_SendTo)
			' + Cast(@ProdEnviorment as varchar)  + ',' + Cast(@SAFEMODE as varchar) + ',' + isnull(@SAFEMODE_SendTo,'')        

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage   


	if (@SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 1) or (@SAFEMODE = 0 and @ProdEnviorment = 1)
	Begin 

	
	Declare @ExcludeEmails Table (EmailTo VarChar(1000))

	Insert Into @ExcludeEmails
	Select 'martink@mskcc.org' Union All
	Select 'thomasd1@mskcc.org' Union All
	Select 'mahoneye@mskcc.org' Union All
	Select 'CottingE@mskcc.org' Union All
	Select 'ahearnk@mskcc.org' Union All
	Select 'johnsonk@mskcc.org' Union All
	Select 'pskarulis@mskcc.org' Union All
	Select 'grovesf@mskcc.org' Union All
	Select 'lander@mskcc.org' Union All
	Select 'zherebei@mskcc.org' Union All
	Select 'perchicw@mskcc.org' Union All
	Select 'hardenj@mskcc.org' Union All
	Select 'jlopez@mskcc.org' Union All
	Select 'besseyk@mskcc.org' Union All
	Select 'ThompsonC@mskcc.org' Union All
	Select 'mcsweeney@mskcc.org' Union All
	Select 'meehana@mskcc.org' Union All
	Select 'haspelj@mskcc.org' Union All
	Select 'KleinJ@mskcc.org' Union All
	Select 'massaguj@mskcc.org' Union All
	Select 'baselgaj@mskcc.org' Union All
	Select 'libermal@mskcc.org' Union All
	Select 'gorrem@mskcc.org' Union All
	Select 'gutnickm@mskcc.org' Union All
	Select 'deangell@mskcc.org' Union All
	Select 'naumr@mskcc.org'



/*************************************************************************
Purpose : Returns list of files and Email to addresses for MSKCC Email Burst report
Inputs :
Returns : None
Created : 29-Sep-2017
History :

*************************************************************************/
	Declare @ResSet Table (	EmailTo VarChar (1000),
							FileName Varchar(1000),
							FileCompression Int,
							EmailTypeID Int,
							EmailBcc VarChar (1000),
							EmailSubject VarChar (1000),
							EmailBody VarChar (max),
							Idx VarChar (100))

	Insert Into @ResSet (
		EmailTo,
		FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody)
	Select Distinct
		D.Field50,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier1_' + Rtrim (D.Field50) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'MSK Supervisor Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		'<html><body>'
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year. Any employee who returns from leave will remain on the report until the end of the year.*  <font color="red">You do not need to take any action, 
this report is meant to be informational.</font><br><br>'
		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here:</b><a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'
		+ '<b><i><u>*Notes:</b></u> <br>'
		+ '•	For 2018 only, this report will date back to 09/11/17 and continue through the end of 2018. 09/11/17 is the date MSK transferred leave management to Unum. All subsequent reports will be calendar year only.<br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i>'
		+ '</body></html>'
/*
		'<html><body>'
		+ 'Attached is your weekly leave report. This report goes back to '
		+ Case Year (getdate()) When 2018 Then '09/11/17' Else '01/01/' + Right (Cast (Year (GetDate()) As Varchar),2) End
		+ ', which is the date MSK transferred leave management to Unum.<br><br>'
		+ '<i>A note about Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i><br><br>'
		+ '<font color="red">Are you looking for timekeeping guidance? You can find MSK’s Timekeeper portal here:</font>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Note: Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028.'
		+ '</body></html>'
*/
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And dbo.mapValidEmail (D.Field50) = 1

Union All

	Select Distinct
		D.Field51,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier2_' + Rtrim (D.Field51) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'MSK Manager Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		'<html><body>'
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year. Any employee who returns from leave will remain on the report until the end of the year.*  <font color="red">You do not need to take any action, 
this report is meant to be informational.</font><br><br>'
		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here:</b><a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'
		+ '<b><i><u>*Notes:</b></u> <br>'
		+ '•	For 2018 only, this report will date back to 09/11/17 and continue through the end of 2018. 09/11/17 is the date MSK transferred leave management to Unum. All subsequent reports will be calendar year only.<br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i>'
		+ '</body></html>'
/*
		'<html><body>'
		+ 'Attached is your weekly leave report. You are receiving this because a manager whom you directly supervise has an employee who requested a leave. This report goes back to '
		+ Case Year (getdate()) When 2018 Then '09/11/17' Else '01/01/' + Right (Cast (Year (GetDate()) As Varchar),2) End
		+ ', which is the date MSK transferred leave management to Unum.<br><br>'
		+ '<i>A note about Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i><br><br>'
		+ '<font color="red">Are you looking for timekeeping guidance? You can find MSK’s Timekeeper portal here:</font>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Note: Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028.'
		+ '</body></html>'
*/
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And dbo.mapValidEmail (D.Field51) = 1

Union All

	Select Distinct
		D.Field52,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier3_' + Rtrim (D.Field52) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'MSK Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		'<html><body>'
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year. Any employee who returns from leave will remain on the report until the end of the year.*  <font color="red">You do not need to take any action, 
this report is meant to be informational.</font><br><br>'
		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here:</b><a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'
		+ '<b><i><u>*Notes:</b></u> <br>'
		+ '•	For 2018 only, this report will date back to 09/11/17 and continue through the end of 2018. 09/11/17 is the date MSK transferred leave management to Unum. All subsequent reports will be calendar year only.<br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i>'
		+ '</body></html>'
/*
		'<html><body>'
		+ 'Attached is your weekly leave report. This report goes back to '
		+ Case Year (getdate()) When 2018 Then '09/11/17' Else '01/01/' + Right (Cast (Year (GetDate()) As Varchar),2) End
		+ ', which is the date MSK transferred leave management to Unum.<br><br>'
		+ '<i>A note about Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i><br><br>'
		+ '<font color="red">Are you looking for timekeeping guidance? You can find MSK’s Timekeeper portal here:</font>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Note: Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028.'
		+ '</body></html>'
*/
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And dbo.mapValidEmail (D.Field52) = 1

Union All

	Select Distinct
		MTo.EmailAddress,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Nursing' + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'MSK Nursing Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		'<html><body>'
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year. Any employee who returns from leave will remain on the report until the end of the year.*  <font color="red">You do not need to take any action, 
this report is meant to be informational.</font><br><br>'
		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here:</b><a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'
		+ '<b><i><u>*Notes:</b></u> <br>'
		+ '•	For 2018 only, this report will date back to 09/11/17 and continue through the end of 2018. 09/11/17 is the date MSK transferred leave management to Unum. All subsequent reports will be calendar year only.<br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i>'
		+ '</body></html>'
/*
		'<html><body>'
		+ 'Attached is your weekly absence report for Nursing. This report goes back to '
		+ Case Year (getdate()) When 2018 Then '09/11/17' Else '01/01/' + Right (Cast (Year (GetDate()) As Varchar),2) End
		+ ', which is the date MSK transferred leave management to Unum.<br><br>'
		+ '<i>A note about Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out), please refer to the status email that was sent to the employee''s direct supervisor.</i><br><br>'
		+ '<font color="red">Are you looking for timekeeping guidance? You can find MSK’s Timekeeper portal here:</font>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>. Note: Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'
		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028.'
		+ '</body></html>'
*/
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Inner Join mapJobsEmailTo MTo
		On	MTo.mapJobsId = MFC.mapJobsID
		And	MTo.eeEmailTypesId = 13
		And	MTo.Active = 1
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And D.Field54 In ('Nursing')
		And (Field54 In ('Nursing','Nursing Support Job Group','Nurse Anesthetist Job Group') or Field53 = 'Nurse Practitioner' or Field51	= 'mccormi1@mskcc.org')
	Order By 1

	update @ResSet
	set EmailSubject = replace(EmailSubject,'encryptme','') + ' -- ' + EmailTo 
	where @SAFEMODE = 1 
		and  isnull(@SAFEMODE_SendTo,'') LIKE '%_@__%.__%' 
		and isnull(@SAFEMODE_SendTo,'') not Like '%@@%'


	update @ResSet
	set EmailTo = @SAFEMODE_SendTo
	where @SAFEMODE = 1 
		and  isnull(@SAFEMODE_SendTo,'') LIKE '%_@__%.__%' 
		and isnull(@SAFEMODE_SendTo,'') not Like '%@@%'


	Select
		Res.EmailTo,
		FileName + ',D:\CustomerTemplates\MSKCC\UNDERSTANDING YOUR UNUM REPORT.xls' As FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody
	From @ResSet Res
	Left Join @ExcludeEmails Ex
		On Res.EmailTo = Ex.EmailTo
	Where Ex.EmailTo Is Null
	Order By Res.FileName
	End 
	else
	Begin
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)   
	
		-- Store the Error Message in the var    
		SELECT @varMessage = 'Error Using Email Burst - Safe Mode Settings: (ProdEnv, SafeMode, @SAFEMODE_SendTo )' + Cast(@ProdEnviorment as varchar)  + ', ' + Cast(@SAFEMODE as varchar) + ', ' + isnull(@SAFEMODE_SendTo,'')     
	
		 --This will Raise the Error with the SP Name :: Error Message Set Above    
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

End

go
dba.stagetodbo
go
