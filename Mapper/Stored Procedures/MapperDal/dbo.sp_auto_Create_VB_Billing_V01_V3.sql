Create Procedure stage.sp_auto_Create_VB_Billing_V01_V3 (
	@intClientID int,
	@intTemplateJobID int,
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varFileNameFormat varchar(10),
	@xmlGroups xml,
	@xmlEBCNsExclude xml,
	@xmlEBCNsInclude xml,
	@xmlProducts xml,
	@xmlFields xml,
	@bitFilterEBCNsExclude bit,
	@bitFilterEBCNsInclude bit,
	@intFileTypesID Int,
	@bitPrintHeader Bit,
	@intDelimTypesID Int,
	@varGroupBy VarChar(255),
	@varFrequency VarChar(255),
	@ChangeFileDestination varchar(4000),
	@intNewJobID int = NULL output)

As Begin

	/*************************************************************************
	Purpose :	Creates a VB Billing V01 interface
	Created :	29-Jul-2020
	History :	
	*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @intTemplateEmpID int = 99999
	Declare @CurrentFileFormatsId Int
	Declare @NewFileFormatsId Int
	Declare @intFTPNewJobID Int

	Begin Transaction

	Begin Try

		/*********************************************************************  
		Get File Formats Id
		*********************************************************************/  
		Select @CurrentFileFormatsId = JFF.mapFileFormatsID
		From mapJobsFileFormats Jff
		Inner Join mapFileFormats FF
			On FF.mapFileFormatsID = Jff.mapFileFormatsID
		where mapJobsID = @intTemplateJobID
			And FormatName Not Like '%Trailer%'

		Set @NewFileFormatsId = @CurrentFileFormatsId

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
			And isnull (FileName,'') <> 'InvalidSSN'

		Update mfc
			Set	FileDirectory = Replace(FileDirectory,'?ClientName?',@varSafeClientName),
				DataChangeDate = GetDate(),
				AuditLogonID = SUSER_SNAME()
		From mapFileCreator mfc
		Where mapJobsID = @intNewJobID
			And FileName = 'InvalidSSN'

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
		IF (@bitFilterEBCNsExclude = 1)
		Begin
			Declare @varEBCNList varchar(2000)

			Declare @intBusinessRuleID INT = (Select MAX(mapBusinessRulesID) + 1 From mapBusinessRules)

			Declare @varFilterSql varchar(2047) =
			'Delete From voldmCaseCustomizationChange Where mapJobID = @intJobsID AND SourceDivisionID IN (?EBCNs)
			Delete From voldmPolicyCurrent Where mapJobID = @intJobsID AND SourceDivisionID IN (?EBCNs)'

			Select
				@varEBCNList = IsNull(@varEBCNList + ',','') + '''' + tbl.col.value('@Value[1]', 'varchar(255)') + ''''
			From @xmlEBCNsExclude.nodes('/rows/row') tbl(col)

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

		/*************************************************************************
		 Create Business Rule and Process Order to filter Include EBCNs
		*************************************************************************/
		IF (@bitFilterEBCNsInclude = 1)
		Begin
			Declare @varEBCNListInclude varchar(2000)

			Declare @intBusinessRuleIncludeID Int = (Select MAX(mapBusinessRulesID) + 1 From mapBusinessRules)

			Declare @varFilterIncludeSql varchar(2047) =
			'Delete From voldmCaseCustomizationChange Where mapJobID = @intJobsID And SourceDivisionID Not In (?EBCNs)
			Delete From voldmPolicyCurrent Where mapJobID = @intJobsID And SourceDivisionID Not In (?EBCNs)'

			Select
				@varEBCNListInclude = IsNull(@varEBCNListInclude + ',','') + '''' + tbl.col.value('@Value[1]', 'varchar(255)') + ''''
			From @xmlEBCNsInclude.nodes('/rows/row') tbl(col)

			Set @varFilterIncludeSql = Replace(@varFilterIncludeSql,'?EBCNs',@varEBCNListInclude)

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
				@intBusinessRuleIncludeID,
				mapEmployersID,
				mapJobsID,
				'Filter EBCNs Include',
				2,
				@varFilterIncludeSql,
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
				37,
				2,
				0,
				NULL,
				NULL,
				@intBusinessRuleIncludeID,
				'Filter EBCNs Include',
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
		  Update Group By
		*******************************************************************/
		Update JR
			Set value = @varGroupBy
		From mapJobsRegistry JR
		Where	mapJobsID = @intNewJobID
			And	KeyValue = 'VBGrouping'

		/******************************************************************
		  Create Field Formats
		*******************************************************************/
		If Exists (Select *
					From @xmlFields.nodes('/rows/row') tbl(col) 
					Inner Join mapFieldFormats F
						On F.mapFileFormatsId = @CurrentFileFormatsId
						And F.FieldName = tbl.col.value('@FieldName[1]', 'varchar(100)')
						And (   tbl.col.value('@HeaderName[1]', 'varchar(100)') <> F.HeaderName
							 or tbl.col.value('@SortOrder[1]', 'int') <> F.FieldOrder
							 or tbl.col.value('@FileActive[1]', 'bit') <> F.FileActive))
		Begin

			Select
				@NewFileFormatsId = max (mapFileFormatsID) + 1
			From mapFileFormats

			Insert Into mapFileFormats (
				mapFileFormatsId,
				FormatName,
				FormatDesc,
				Locked)
			Select
				@NewFileFormatsId,
				Left (Replace (FormatName,'[Wizard]','Custom' + @varSafeClientName),50),
				Left (Replace (FormatDesc,'[Wizard]','Custom' + @varSafeClientName),2000),
				Locked
			From mapFileFormats
			Where mapfileformatsid = @CurrentFileFormatsId

			Insert Into mapFieldFormats (
				mapFileFormatsID,
				mapTablesID,
				FieldName,
				FieldOrder,
				Length,
				PositionStart,
				Justification,
				FileActive,
				TableFieldLength,
				TableActive,
				ZeroPad,
				CompareChanges,
				HeaderName,
				MinLength,
				mapRequiredID,
				mapFieldTypeID,
				mapDataElementID,
				mapPrimaryKey,
				mapValidationID,
				mapValidationSeverity,
				mapValidationErrorMessage)
			Select
				@NewFileFormatsId,
				mapTablesID,
				FieldName,
				tbl.col.value('@SortOrder[1]', 'int'),
				Length,
				PositionStart,
				Justification,
				tbl.col.value('@FileActive[1]', 'bit'),
				TableFieldLength,
				TableActive,
				ZeroPad,
				CompareChanges,
				tbl.col.value('@HeaderName[1]', 'varchar(100)'),
				MinLength,
				mapRequiredID,
				mapFieldTypeID,
				mapDataElementID,
				mapPrimaryKey,
				mapValidationID,
				mapValidationSeverity,
				mapValidationErrorMessage
			From @xmlFields.nodes('/rows/row') tbl(col) 
			Inner Join mapFieldFormats F
				On F.mapFileFormatsId = @CurrentFileFormatsId
				And F.FieldName = tbl.col.value('@FieldName[1]', 'varchar(100)')
			
			Update F
				Set PositionStart = 1
			From mapFieldFormats F
			Where 
					F.mapFileFormatsID = @NewFileFormatsId
				And F.FieldOrder = (Select Min (FieldOrder) From mapFieldFormats Where mapFileFormatsID = @NewFileFormatsId And FileActive = 1)

			Declare @idx int = 2
			While @idx <= (Select max (FieldOrder) From mapFieldFormats Where mapFileFormatsID = @NewFileFormatsId)

			Begin
				Update F
					Set PositionStart = F2.PositionStart + f2.Length
				From mapFieldFormats F
				Inner Join mapFieldFormats F2
					On	F2.mapFileFormatsID = F.mapFileFormatsID
					And	F2.FieldOrder = (Select max (FieldOrder) From mapFieldFormats F3 Where F3.mapFileFormatsID = F.mapFileFormatsID And F3.FieldOrder < F.FieldOrder And F3.FileActive = 1)
				Where 
						F.mapFileFormatsID = @NewFileFormatsId
					And F.FieldOrder = @idx
					And F.FileActive = 1
				
				Set @idx = @idx + 1
			End

			Update mapJobsFileFormats
				Set mapFileFormatsId = @NewFileFormatsId
			Where
					mapJobsID = @intNewJobID
				And	mapFileFormatsID = @CurrentFileFormatsId

			Update mapFileCreator
				Set mapFileFormatsId = @NewFileFormatsId
			Where
					mapJobsID = @intNewJobID
				And	mapFileFormatsID = @CurrentFileFormatsId
	
		End

		/******************************************************************
		  Create Field Formats
		*******************************************************************/

		If Exists (Select *
				From @xmlFields.nodes('/rows/row') tbl(col)
				Where tbl.col.value('@LeaveBlank[1]', 'bit') = 1)
		Begin
			Insert Into mapDMField (
				mapJobsID,
				mapDMTableID,
				InsertFieldName,
				ColumnOrder,
				mapDMMapTypeID,
				DataChangeDate)
			Select
				@intNewJobID,
				F.mapDMTableID,
				F.InsertFieldName,
				F.ColumnOrder,
				2,
				GetDate()
			From @xmlFields.nodes('/rows/row') tbl(col)
			Inner Join mapDMTableClause TC
				On TC.mapJobsId = @intNewJobID
			Inner Join mapDMField F
				On	F.mapJobsId = -2
				And	F.mapDMTableID = TC.mapDMTableID
				And F.InsertFieldName = tbl.col.value('@FieldName[1]', 'varchar(100)')
			Where tbl.col.value('@FileActive[1]', 'bit') = 1
				And tbl.col.value('@LeaveBlank[1]', 'bit') = 1

		End

		/*************************************************************************
		 Update FTP
		*************************************************************************/
		Update FTP
			Set	URL = @ChangeFileDestination,
				Description = Replace (FTPT.Description,'?ClientName?',@varSafeClientName),
				Path = '',
				GetFileName = IsNull (@varFileNamePrefix,'') + IsNull (@varFileName,'') + IsNull (@varFileNameSuffix,'')
		From mapjobsftp FTP
		Inner Join mapjobsftp FTPT
			On FTPT.mapJobsId = @intTemplateJobID
		Where FTP.mapJobsID = @intNewJobID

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



