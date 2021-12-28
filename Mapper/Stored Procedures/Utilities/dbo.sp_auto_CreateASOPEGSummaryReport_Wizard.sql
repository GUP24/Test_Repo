Create Procedure stage.sp_auto_CreateASOPEGSummaryReport_Wizard (
	@intEmployerID int,
	@varJobClientName varchar(21),
	@varReportClientName varchar(255),
	@varEffectiveDate varchar(20),
	@varPolicy varchar(50),
	@varDivisions varchar (max),
	@varBenefitType varchar(20),
	@varPayGroup varchar(20),
	@varPegs varchar(255) = Null,
	@varFilePassword varchar(50) = Null,
	@intPeriodEndOffSet int = Null,
	@intPeriodFrequency int = Null,
	@intPeriodLength int = Null,
	@intNewJobID int = Null output)

As
Begin

	/******************************************************************
	Purpose : ThIs Proc will Setup a new ASO Payment Summary Report
	broken out by PEG.

	Inputs :

	Returns : None

	Authors : Sean Macklin 14-July-2017

	History:

	Notes:

	Declare @intEmployerID int

	Exec sp_auto_CreateASOFundingReport @intEmployerID = 300,
	@varJobClientName = 'ACME',
	@varReportClientName = 'ACME Incorporated',
	@varEffectiveDate = 01/23/4567
	@varPolicy = '12345678',
	@varBenefitType = 'SIS',
	@varPayGroup = '001',
	@varFilePassword = 'Password',
	@intPeriodEndOffSet = Null,
	@intPeriodFrequency = Null,
	@intPeriodLength = Null
	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varLogMsg varchar(255)

	Declare @varJobName varchar(50)

	Declare @intTemplateJobId int
	Declare @intTemplateEmpId int
	Declare @intJobId int
	Declare @varPegDesc varchar(255)

	Set @intTemplateJobId = 1924
	Set @intTemplateEmpId = 99999

	/******************************************************************
	Copy Job
	*******************************************************************/
	Exec sp_auto_CopyJob @intTemplateEmpId, @intTemplateJobId, @intEmployerID

	/******************************************************************
	Get New Job Id
	*******************************************************************/
	Select
		@intJobId = Max(mapJobsID)
	From mapJobs
	Where	mapEmployersID = @intEmployerID
		And ActiveJob = 1

	Set @intNewJobID = @intJobId

	/******************************************************************
	Clean Up Business Rule Names
	*******************************************************************/
	Update mbr
		Set RuleName = Replace(RuleName,'COPY OF ','')
	From mapBusinessRules mbr
	Where	mapJobsID = @intJobId
		And RuleName Like 'COPY OF %'

	/******************************************************************
	Set Peg Description to be used in JobName And Job File Path
	*******************************************************************/
	Set @varPegDesc =	Case
							When @varPegs Is Null Then 'All'
							When @varPegs Like '%,%' Then 'Multiple'
							Else Replace(@varPegs,' ','')
						End

	/******************************************************************
	Update Job Name
	*******************************************************************/
	Update mapJobs
		Set JobName = @varJobClientName + ' ' + @varPolicy + ' ' + @varPayGroup + ' - Funding (PEG)'
	Where mapJobsID = @intJobId

	/******************************************************************
	Update File Password
	*******************************************************************/
	Update mapJobZip
		Set Password = @varFilePassword
	Where	mapJobsID = @intJobId
		And @varFilePassword Is Not Null

	/******************************************************************
	Update File Creator Name And Folder
	*******************************************************************/
	Declare @intJobNum int
	Declare @tmpClientName varchar(255)
	Declare @varFileDirectory varchar(2000)
	Declare @varFileName varchar(255)

	Set @tmpClientName = @varJobClientName
	Set @intJobNum = 1

	Set @tmpClientName = Replace(@tmpClientName,'\','')
	Set @tmpClientName = Replace(@tmpClientName,'/','')
	Set @tmpClientName = Replace(@tmpClientName,':','')
	Set @tmpClientName = Replace(@tmpClientName,'"','')
	Set @tmpClientName = Replace(@tmpClientName,'*','')
	Set @tmpClientName = Replace(@tmpClientName,'?','')
	Set @tmpClientName = Replace(@tmpClientName,'<','')
	Set @tmpClientName = Replace(@tmpClientName,'>','')
	Set @tmpClientName = Replace(@tmpClientName,'|','')
	Set @tmpClientName = Replace(@tmpClientName,' ','')

	Set @varFileDirectory = 'D:\Interface\Out\ASO_Reports\'
							+ @tmpClientName + '_'
							+ @varPolicy + '_'
							+ @varPayGroup
							+ '\PaymentFundingByPeg_'
							+ Case When @varPegDesc = 'Multiple' Then 'Multiple_' + Convert(varchar, @intNewJobID) Else @varPegDesc End
							+ '\Data\'

	Set @varFileName = 'ASO_' + @tmpClientName + '_' + @varPolicy + '_' + @varPayGroup + '_' + @varPegDesc + '_SummaryByPEG'

	Update mapFileCreator
		Set FileDirectory = @varFileDirectory,
			FileName = @varFileName
	Where	mapJobsID = @intJobId

	/******************************************************************
	Update Job Registry Settings
	*******************************************************************/

	Update mapJobsRegistry
		Set Value = @varBenefitType
	Where	KeyValue = 'BenefitType'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = @varReportClientName
	Where	KeyValue = 'ClientName'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = @varEffectiveDate
	Where	KeyValue = 'EffectiveDate'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = 'Unum ASO Banking Summary by PEG Report - Policy ' + @varPolicy + ', PayGroup ' + @varPayGroup + ', PEG ' + @varPegDesc
	Where	KeyValue = 'EmailJobName'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = '''' + @varPayGroup + ''''
	Where	KeyValue = 'PayGroup'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = Case
						When Convert(varchar, @intPeriodEndOffSet) Is Null Then '-1'
						Else Convert(varchar, @intPeriodEndOffSet)
					End
	Where	KeyValue = 'PeriodEndOffSet'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = Convert(varchar, @intPeriodFrequency)
	Where	KeyValue = 'PeriodFrequency'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = Case
						When Convert(varchar, @intPeriodLength) Is Null Then '1'
						Else Convert(varchar, @intPeriodLength)
					End
	Where	KeyValue = 'PeriodLength'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = @varPolicy
	Where	KeyValue = 'Policy'
		And mapJobsID = @intJobId

	Update mapJobsRegistry
		Set Value = Replace(@varPegs,' ','')
	Where	KeyValue = 'PEGs'
		And mapJobsID = @intJobId

	If (@intPeriodLength Is Null And @intPeriodFrequency Is Not Null)
		Exec sp_get_ASO_Report_Next_Period_Length @intJobId, @intEmployerID

	/*************************************************************************
	Create Business Rule And Process Order to filter Divisions
	*************************************************************************/
	IF IsNull (@varDivisions,'') <> ''
	Begin

		Declare @intBusinessRuleID Int = (Select Max (mapBusinessRulesID) + 1 From mapBusinessRules)

		Set @varDivisions = Replace(RTrim (LTrim(@varDivisions)),' ',',')

		Insert Into mapBusinessRules (
			mapBusinessRulesID,
			mapEmployersID,
			mapJobsID,
			RuleName,
			mapSysProcessTypesID,
			SQLorSP,
			SystemRule,
			Active)
		Select
			@intBusinessRuleID,
			mapEmployersID,
			mapJobsID,
			'Filter Divisions',
			2,
			'Delete From asoBankingDetailFields Where mapJobID = @intJobsID And DivisionNumber Not In (' + @varDivisions + ')',
			0,
			1
		From mapJobs
		Where
			mapJobsID = @intNewJobID

		Insert Into mapProcessOrder (
			mapEmployersID,
			mapJobsID,
			ProcessOrder,
			mapFunctionsID,
			UsesMapFileLoadLogID,
			TableName,
			TableFieldName,
			Value,
			ProcessDescription,
			ActiveProcess,
			WebActive,
			DataChangeDate,
			AuditLogonID)
		Select
			mapEmployersID,
			mapJobsID,
			31,
			2,
			0,
			Null,
			Null,
			@intBusinessRuleID,
			'Filter Divisions',
			1,
			1,
			GETDATE(),
			SUSER_SNAME()
		From mapJobs
		Where
			mapJobsID = @intNewJobID
	End

	Return

End
Go

Exec dba.StageToDBO
Go