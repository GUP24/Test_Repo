Create Procedure stage.sp_get_EmailList_Burst_MSKCC_Push
	(
		@intJobID int
	)

As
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
		
--		+ '<p style="font-family:Calibri;font-size:11pt;"><i>'
		+ '<p style="font-family:Verdana;font-size:10pt;"><i>'
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year.'
		+ ' Any employee who returns from leave will remain on the report until the end of the year.'
		+ ' *<font color="red">You do not need to take any action, this report is meant to be informational. </font><br><br>'

		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here: </b>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>.'
		+ ' Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'

		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+ ' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'

		+ '<b><u>Note:</b></u> <br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out),'
		+ ' please refer to the status email that was sent to the employee''s direct supervisor.<br><br>'

		+ '<span style="background-color: #FFFF00"><B>NOTE: If the employee’s absence is related to COVID-19, please refer to the timekeeping flowchart on OneMSK instead of the instructions below:</B>'
		+ ' <a href="https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf">https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf</a>.</Span><br><br>'

		+ '<B>CODING INSTRUCTIONS:</B> Match the “Leave Reason” indicated above to the corresponding coding instructions below. Code as instructed below unless an employee is DENIED for all leave policies above. Visit MSK’s' 
		+ ' Timekeeper Portal for detailed timekeeping guidance.<br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (CONTINUOUS LEAVE ONLY)</B>  Leave Reasons include; <font color="Blue"><b>EE Health, Pregnancy Related</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></Font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours for <b>hourly employees</b> or salary continuation <font color="red"><b>(SCP)</b></font>' 
		+ ' for <b>salaried employees.</b><br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (INTERMITTENT LEAVES ONLY)</B> Leave Reasons include; <font color="Blue"><b>EE Health</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></font> with the regularly scheduled hours.<br> '
		+ '<b>Note:</b> An employee may choose to use available vacation before switching to unpaid time.<br><br>'

		+ '<B><U>BONDING TIME</B></U>   Leave Reasons include; <font color="Blue"><b>Newborn Mother, Newborn Paternity, Adoption, Foster Care</font></b><br>'
		+ 'Code parental leave <font color="red"><b>(PAR)</b></Font> for 6 weeks (dates specified above as “MSK Paid Parental - Approved”), then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours <b>unless</b>' 
		+ ' the employee chooses to use'
		+ 'vacation <font color="red"><b>(VAC)</b></Font>.<br>'
		+ '<b>Note:</b> If FMLA status is approved beyond MSK Paid Parental approved time, all but 5 vacation days must be used before coding unpaid time.<br><br>'

		+ '<B><U>FAMILY MEMBER ILLNESS</B></U>   Leave Reasons include; <font color="Blue"><b>Child Health, Domestic Partner, Grandchild Health, Grandparent Health, Military Caregiver, Parent Health, Parent in Law Health, Sibling Health,'
		+ ' Spouse Health</font></b><br>'
		+ 'Code vacation <font color="red"><b>(VAC)</b></Font>, until 5 days of vacation time remain in bank, then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours. If the leave is intermittent and the employee has less'
		+ ' than 5 vacation days available, you will need to inquire with the employee for <b>each</b> absence if he/she would like to apply vacation or go unpaid.<br>'
		+ '<b>Note:</b> Sick Pay <font color="red"><b>(SCK)</b></Font> <B><U>CANNOT</B></U> be used to care for a family member.<br><br>'

		+ '<B>Visit MSK’s Timekeeper Portal for additional timekeeping guidance</B><br><br>'

		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a> (copy and paste URL into your browser)<br><br>'
		
		+ '</i></p>'
		+ '</body></html>'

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
		
		+ '<p style="font-family:Verdana;font-size:10pt;"><i>'

		+ 'You are receiving this because a manager whom you directly supervise has an employee who requested a leave.<br><br>'
		
		+ 'Attached is your weekly leave report to provide you with a complete leave history for the calendar year.' 
		+ ' Any employee who returns from leave will remain on the report until the end of the year.' 
		+ ' *<font color="red">You do not need to take any action, this report is meant to be informational.</font><br><br>'
		
		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here: </b>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>.'
		+ ' Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'

		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+ ' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond.<br><br>'

		+ '<b><u>Note:</b></u> <br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out),'
		+ ' please refer to the status email that was sent to the employee''s direct supervisor.<br><br>'

		+ '<span style="background-color: #FFFF00"><B>NOTE: If the employee’s absence is related to COVID-19, please refer to the timekeeping flowchart on OneMSK instead of the instructions below:</B>'
		+ ' <a href="https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf">https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf</a>.</Span><br><br>'

		+ '<B>CODING INSTRUCTIONS:</B> Match the “Leave Reason” indicated above to the corresponding coding instructions below. Code as instructed below unless an employee is DENIED for all leave policies above. Visit MSK’s' 
		+ ' Timekeeper Portal for detailed timekeeping guidance.<br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (CONTINUOUS LEAVE ONLY)</B>  Leave Reasons include; <font color="Blue"><b>EE Health, Pregnancy Related</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></Font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours for <b>hourly employees</b> or salary continuation <font color="red"><b>(SCP)</b></font>' 
		+ ' for <b>salaried employees.</b><br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (INTERMITTENT LEAVES ONLY)</B> Leave Reasons include; <font color="Blue"><b>EE Health</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></font> with the regularly scheduled hours.<br> '
		+ '<b>Note:</b> An employee may choose to use available vacation before switching to unpaid time.<br><br>'

		+ '<B><U>BONDING TIME</B></U>   Leave Reasons include; <font color="Blue"><b>Newborn Mother, Newborn Paternity, Adoption, Foster Care</font></b><br>'
		+ 'Code parental leave <font color="red"><b>(PAR)</b></Font> for 6 weeks (dates specified above as “MSK Paid Parental - Approved”), then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours <b>unless</b>' 
		+ ' the employee chooses to use'
		+ 'vacation <font color="red"><b>(VAC)</b></Font>.<br>'
		+ '<b>Note:</b> If FMLA status is approved beyond MSK Paid Parental approved time, all but 5 vacation days must be used before coding unpaid time.<br><br>'

		+ '<B><U>FAMILY MEMBER ILLNESS</B></U>   Leave Reasons include; <font color="Blue"><b>Child Health, Domestic Partner, Grandchild Health, Grandparent Health, Military Caregiver, Parent Health, Parent in Law Health, Sibling Health,'
		+ ' Spouse Health</font></b><br>'
		+ 'Code vacation <font color="red"><b>(VAC)</b></Font>, until 5 days of vacation time remain in bank, then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours. If the leave is intermittent and the employee has less'
		+ ' than 5 vacation days available, you will need to inquire with the employee for <b>each</b> absence if he/she would like to apply vacation or go unpaid.<br>'
		+ '<b>Note:</b> Sick Pay <font color="red"><b>(SCK)</b></Font> <B><U>CANNOT</B></U> be used to care for a family member.<br><br>'

		+ '<B>Visit MSK’s Timekeeper Portal for additional timekeeping guidance</B><br><br>'

		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a> (copy and paste URL into your browser)<br><br>'
		
		+ '</i></p>'
		+ '</body></html>'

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

		+ '<p style="font-family:Verdana;font-size:10pt;"><i>'

		+ 'Attached is your weekly absence report for Nursing to provide you with a complete leave history for the calendar year.'
		+ ' Any employee who returns from leave will remain on the report until the end of the year.' 
		+ ' *<font color="red">You do not need to take any action, this report is meant to be informational.</font><br><br>'

		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here: </b>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>.'
		+ ' Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'

		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'

		+ '<b><u>Note:</b></u> <br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out),'
		+ ' please refer to the status email that was sent to the employee''s direct supervisor.<br><br>'

		+ '<span style="background-color: #FFFF00"><B>NOTE: If the employee’s absence is related to COVID-19, please refer to the timekeeping flowchart on OneMSK instead of the instructions below:</B>'
		+ ' <a href="https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf">https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf</a>.</Span><br><br>'

		+ '<B>CODING INSTRUCTIONS:</B> Match the “Leave Reason” indicated above to the corresponding coding instructions below. Code as instructed below unless an employee is DENIED for all leave policies above. Visit MSK’s' 
		+ ' Timekeeper Portal for detailed timekeeping guidance.<br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (CONTINUOUS LEAVE ONLY)</B>  Leave Reasons include; <font color="Blue"><b>EE Health, Pregnancy Related</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></Font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours for <b>hourly employees</b> or salary continuation <font color="red"><b>(SCP)</b></font>' 
		+ ' for <b>salaried employees.</b><br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (INTERMITTENT LEAVES ONLY)</B> Leave Reasons include; <font color="Blue"><b>EE Health</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></font> with the regularly scheduled hours.<br> '
		+ '<b>Note:</b> An employee may choose to use available vacation before switching to unpaid time.<br><br>'

		+ '<B><U>BONDING TIME</B></U>   Leave Reasons include; <font color="Blue"><b>Newborn Mother, Newborn Paternity, Adoption, Foster Care</font></b><br>'
		+ 'Code parental leave <font color="red"><b>(PAR)</b></Font> for 6 weeks (dates specified above as “MSK Paid Parental - Approved”), then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours <b>unless</b>' 
		+ ' the employee chooses to use'
		+ 'vacation <font color="red"><b>(VAC)</b></Font>.<br>'
		+ '<b>Note:</b> If FMLA status is approved beyond MSK Paid Parental approved time, all but 5 vacation days must be used before coding unpaid time.<br><br>'

		+ '<B><U>FAMILY MEMBER ILLNESS</B></U>   Leave Reasons include; <font color="Blue"><b>Child Health, Domestic Partner, Grandchild Health, Grandparent Health, Military Caregiver, Parent Health, Parent in Law Health, Sibling Health,'
		+ ' Spouse Health</font></b><br>'
		+ 'Code vacation <font color="red"><b>(VAC)</b></Font>, until 5 days of vacation time remain in bank, then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours. If the leave is intermittent and the employee has less'
		+ ' than 5 vacation days available, you will need to inquire with the employee for <b>each</b> absence if he/she would like to apply vacation or go unpaid.<br>'
		+ '<b>Note:</b> Sick Pay <font color="red"><b>(SCK)</b></Font> <B><U>CANNOT</B></U> be used to care for a family member.<br><br>'

		+ '<B>Visit MSK’s Timekeeper Portal for additional timekeeping guidance</B><br><br>'

		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a> (copy and paste URL into your browser)<br><br>'

		+ '</i></p>'
		+ '</body></html>'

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

		+ '<p style="font-family:Verdana;font-size:10pt;"><i>'

		+ 'Attached is your weekly absence report for Nursing to provide you with a complete leave history for the calendar year.'
		+ ' Any employee who returns from leave will remain on the report until the end of the year.' 
		+ ' *<font color="red">You do not need to take any action, this report is meant to be informational.</font><br><br>'

		+ '<font color="green"><b>Are you looking for timekeeping guidance?</font> You can find MSK’s Timekeeper portal here: </b>'
		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a>.'
		+ ' Unum <b>cannot</b> assist with timekeeping inquiries.<br><br>'

		+ 'Should you have any questions about an employee’s leave status, please contact Unum at (866) 371-6028'
		+' or you can email <a href="mailto:DLMSKQuestions@UNUM.COM"> DLMSKQuestions@UNUM.COM </a> and a Unum specialist will respond. <br><br>'

		+ '<b><u>Note:</b></u> <br>'
		+ '•	For Intermittent Leaves: If you need to review the details regarding frequency and duration (the estimate of how often the employee may call out),'
		+ ' please refer to the status email that was sent to the employee''s direct supervisor.<br><br>'

		+ '<span style="background-color: #FFFF00"><B>NOTE: If the employee’s absence is related to COVID-19, please refer to the timekeeping flowchart on OneMSK instead of the instructions below:</B>'
		+ ' <a href="https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf">https://one.mskcc.org/sites/pub/corp/infectioncontrol/covid19/Managers/COVID-19_timekeepingflowchart.pdf</a>.</Span><br><br>'

		+ '<B>CODING INSTRUCTIONS:</B> Match the “Leave Reason” indicated above to the corresponding coding instructions below. Code as instructed below unless an employee is DENIED for all leave policies above. Visit MSK’s' 
		+ ' Timekeeper Portal for detailed timekeeping guidance.<br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (CONTINUOUS LEAVE ONLY)</B>  Leave Reasons include; <font color="Blue"><b>EE Health, Pregnancy Related</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></Font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours for <b>hourly employees</b> or salary continuation <font color="red"><b>(SCP)</b></font>' 
		+ ' for <b>salaried employees.</b><br><br>'

		+ '<B><U>EMPLOYEE ILLNESS</U> (INTERMITTENT LEAVES ONLY)</B> Leave Reasons include; <font color="Blue"><b>EE Health</font></b><br>'
		+ 'Code sick <font color="red"><b>(SCK)</b></font>, and if sick exhausts then code unpaid <font color="red"><b>(UPB)</b></font> with the regularly scheduled hours.<br> '
		+ '<b>Note:</b> An employee may choose to use available vacation before switching to unpaid time.<br><br>'

		+ '<B><U>BONDING TIME</B></U>   Leave Reasons include; <font color="Blue"><b>Newborn Mother, Newborn Paternity, Adoption, Foster Care</font></b><br>'
		+ 'Code parental leave <font color="red"><b>(PAR)</b></Font> for 6 weeks (dates specified above as “MSK Paid Parental - Approved”), then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours <b>unless</b>' 
		+ ' the employee chooses to use'
		+ 'vacation <font color="red"><b>(VAC)</b></Font>.<br>'
		+ '<b>Note:</b> If FMLA status is approved beyond MSK Paid Parental approved time, all but 5 vacation days must be used before coding unpaid time.<br><br>'

		+ '<B><U>FAMILY MEMBER ILLNESS</B></U>   Leave Reasons include; <font color="Blue"><b>Child Health, Domestic Partner, Grandchild Health, Grandparent Health, Military Caregiver, Parent Health, Parent in Law Health, Sibling Health,'
		+ ' Spouse Health</font></b><br>'
		+ 'Code vacation <font color="red"><b>(VAC)</b></Font>, until 5 days of vacation time remain in bank, then code unpaid <font color="red"><b>(UPB)</b></Font> with the regularly scheduled hours. If the leave is intermittent and the employee has less'
		+ ' than 5 vacation days available, you will need to inquire with the employee for <b>each</b> absence if he/she would like to apply vacation or go unpaid.<br>'
		+ '<b>Note:</b> Sick Pay <font color="red"><b>(SCK)</b></Font> <B><U>CANNOT</B></U> be used to care for a family member.<br><br>'

		+ '<B>Visit MSK’s Timekeeper Portal for additional timekeeping guidance</B><br><br>'

		+ '<a href="https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx">https://one.mskcc.org/sites/pub/hr/Pages/Absence-Management.aspx</a> (copy and paste URL into your browser)<br><br>'

		+ '</i></p>'
		+ '</body></html>'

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
		And Field55 = 'Y'
	Order By 1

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
Go
DBA.StageToDBO
GO