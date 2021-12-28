Create Procedure [stage].[sp_auto_Create_VB_Billing_V01] (
	@intClientID int,
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varFileNameFormat varchar(10),
	@xmlGroups xml,
	@xmlEBCNs xml,
	@xmlProducts xml,
	@bitFilterEBCNs bit,
	@intFileTypesID Int,
	@bitPrintHeader Bit,
	@intDelimTypesID Int,
	@bitChangesOnly Bit,
	@varGroupBy VarChar(255),
	@bitUseChangeView Bit,
	@varFrequency VarChar(255),
	@intNewJobID int = NULL output)



As Begin

	/*************************************************************************
	Purpose :	Creates a VB Billing V01 interface
	Created :	06-Sep-2013
	History :	
	*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @intTemplateJobID int = 1894
	Declare @intTemplateEmpID int = 99999

	Begin Transaction

	Begin Try

		/*********************************************************************  
		Create New Employer  
		*********************************************************************/  
		If (@intClientID Is Null)
		Begin
			If @varNewClientName Is Null
				RaisError('Not enough information provided - the Client Name was not provided!', 16, 1)

			Exec sp_get_New_Employer_For_Business_Area	@intBusinessAreaID = 10,
														@varEmployerName  = @varNewClientName,
														@intSourceExternalID = null,
														@varExcludeEmpList  = '99999',
														@intNewEmployerID  = @intClientID output  
		End

		/*************************************************************************
		 Copy Template Job
		*************************************************************************/
		Exec sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID output

		/******************************************************************
		  Clean Up Business Rule Names
		*******************************************************************/
		Update mbr
			Set RuleName = Replace(RuleName,'COPY OF ','')
		From mapBusinessRules mbr
		Where	mapJobsID = @intNewJobID
			And	RuleName LIKE 'COPY OF %'

		/*************************************************************************
		 Update FileCreator
		*************************************************************************/
		Update mfc
			Set	FileNamePrefix = @varFileNamePrefix,
				FileName = @varFileName,
				FileNameSuffix = @varFileNameSuffix,
				FileDirectory = Replace(FileDirectory,'?ClientName?',@varSafeClientName),
				mapFileTypesId =  @intFileTypesID,
				mapDelimTypesId = Case When @intDelimTypesID <> -1 Then @intDelimTypesID End,
				PrintHeader = @bitPrintHeader,
				DataChangeDate = GetDate(),
				AuditLogonID = SUSER_SNAME()
		From mapFileCreator mfc
		Where mapJobsID = @intNewJobID

		/*************************************************************************
		 Update mapJobsRegistry StaticFileName (if applicable)
		*************************************************************************/
		If (IsNumeric(@varFileNameFormat) = 1)
		Begin
			Exec sp_Update_Job_Registry_Value @intNewJobID, 'StaticFileName', @varFileNameFormat
		End

		/*************************************************************************
		 Update Job Name
		*************************************************************************/
		Update mapJobs
			Set JobName = @varNewClientName + ' - V01 VOB Import'
		Where mapJobsID = @intNewJobID

		/*************************************************************************
		 Populate mapJobVBGroup
		*************************************************************************/
		Insert Into mapJobVBGroup (
			mapJobID,
			GroupID,
			GroupDescription,
			ConversionValue,
			Active,
			DataChangeDate,
			AuditLogonID)
		Select
			@intNewJobID,
			tbl.col.value('@GroupID[1]', 'varchar(10)'),
			tbl.col.value('@GroupName[1]', 'varchar(60)'),
			NULL,
			1,
			GETDATE(),
			SUSER_SNAME()
		From @xmlGroups.nodes('/rows/row') tbl(col)

		/*************************************************************************
		 Populate mapJobVBProduct
		*************************************************************************/
		Insert INTO mapJobVBProduct (
			mapJobID,
			ProductID,
			ProductDescription,
			ConversionValue,
			Active,
			DataChangeDate,
			AuditLogonID)
		Select
			@intNewJobID,
			tbl.col.value('@ProductID[1]', 'varchar(20)'),
			tbl.col.value('@BusinessLineCode[1]', 'varchar(255)'),
			tbl.col.value('@ConversionValue[1]', 'varchar(255)'),  
			tbl.col.value('@Active[1]', 'bit'),  
			GETDATE(),
			SUSER_SNAME()
		From @xmlProducts.nodes('/rows/row') tbl(col)

		/*************************************************************************
		 Create Business Rule and Process Order to filter EBCNs
		*************************************************************************/
		IF (@bitFilterEBCNs = 1)
		Begin
			Declare @varEBCNList varchar(2000)

			Declare @intBusinessRuleID INT = (Select MAX(mapBusinessRulesID) + 1 From mapBusinessRules)

			Declare @varFilterSql varchar(2047) =
			'Delete From voldmCaseCustomizationChange Where mapJobID = @intJobsID AND SourceDivisionID IN (?EBCNs)
			Delete From voldmPolicyCurrent Where mapJobID = @intJobsID AND SourceDivisionID IN (?EBCNs)'

			Select
				@varEBCNList = IsNull(@varEBCNList + ',','') + '''' + tbl.col.value('@Value[1]', 'varchar(255)') + ''''
			From @xmlEBCNs.nodes('/rows/row') tbl(col)

			Set @varFilterSql = Replace(@varFilterSql,'?EBCNs',@varEBCNList)

			Insert INTO mapBusinessRules (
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
				'Filter EBCNs',
				2,
				@varFilterSql,
				0,
				1
			From mapJobs
			Where mapJobsID = @intNewJobID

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
				35,
				2,
				0,
				NULL,
				NULL,
				@intBusinessRuleID,
				'Filter EBCNs',
				1,
				1, 
				GETDATE(),
				SUSER_SNAME()
			From mapJobs
			Where mapJobsID = @intNewJobID
		End

		/******************************************************************
		  Update Frequency
		*******************************************************************/
		Update JR
			Set value = @varFrequency
		From mapJobsRegistry JR
		Where	mapJobsID = @intNewJobID
			And	KeyValue = 'VBViewFrequencyCode'

		/******************************************************************
		  Update Changes Only
		*******************************************************************/
		Update JR
			Set value = @bitChangesOnly
		From mapJobsRegistry JR
		Where	mapJobsID = @intNewJobID
			And	KeyValue = 'VBChangesOnly'
		/******************************************************************
		  Update Use Change View
		*******************************************************************/
		Update JR
			Set value = @bitUseChangeView
		From mapJobsRegistry JR
		Where	mapJobsID = @intNewJobID
			And	KeyValue = 'VBUseChangeView'
		/******************************************************************
		  Update Group By
		*******************************************************************/
		Update JR
			Set value = @varGroupBy
		From mapJobsRegistry JR
		Where	mapJobsID = @intNewJobID
			And	KeyValue = 'VBGrouping'

	End Try

	Begin Catch
		--Get the SP Name From the SysObjects Table
		Select @varSPName = Name From SysObjects Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		If @@TRANCOUNT > 0
			Rollback Transaction

		RaisError(@varMessage, 16, 1)

	End Catch

	If @@TRANCOUNT > 0
		Commit Transaction;

End
Go

Exec dba.StageToDbo
Go



