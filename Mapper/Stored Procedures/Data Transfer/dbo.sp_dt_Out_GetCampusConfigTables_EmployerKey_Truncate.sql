SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate] 
										(
										@mapEmployersId 				int,
			     						@mapJobsId 						int,
			     						@varLSPrefix 				varchar(500),
			     						@intEmployers 					int = 1,
			     						@intEmployersLocation			int = 1,
			     						@intProducts					int = 1,
			     						@intOptions						int = 1,
			     						@intOrgFieldsValues				int = 0,
			     						@intPayCycleAndCalendar			int = 0,
			     						@intClassesOptions 				int = 0,
			     						@intClasses 					int = 0,
			     						@inteePersonStatus 				int = 0,
			     						@intNegativesOptions 			int = 0,
			     						@inteeCoverageLevels 			int = 0,
			     						@intOptionsCoverageLevels 		int = 0,
										@inteeEvents 					int = 0,
										@inteeElectionType 				int = 0,
										@inteeDependentRelation 		int = 0,
										@inteeGender					int = 0,
										@inteeMaritalStatus				int = 0,
										@inteeSalutation				int	= 0,
										@inteeDependentStatus			int = 0,
										@intEmployerPersonStatus		int = 0,
										@intEmployersLocationOption		int	= 0,
										@intEmployerDependentRelation 	int = 0,
										@intOptionsLevels				int = 0,
										@intNextYearPayCycleAndCalendar	int = 0,
										@intPrintSQLOnly				int = 0
										)

			     
/******************************************************************
Purpose :   

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created
			Hung Bui				Modified	07/17/2001
									1) Dropped LinkedServer
									2) Add LinkedServer
									3) Using variable names for ServerName, DatabaseName, UserName,
										and Password
			Christopher Richards	Modified	07/26/2001
									--Reads the Direction of the Load
									to grab the Source or Dest Server
									--Changed the Delete statement of the
									mapperCampus Tables so that just
									the records for the mapEmployersID 
									and mapJobs ID are Deleted
			Hung Bui				Modified	06/12/2002
									Added code to retrieve more campus tables.
			Hung Bui				Modified	02/24/2003
									Added code to pull current paycycle information for inbound interface
			Christopher Richards	Modified 	4/18/2003
									Added code to truncate the OptionLevels Table
			Thuy Bui				08/11/2004		Added code to get data from eeStates table
			Richard Collins			08/22/2005		Changed Delete From to TRUNC. on eeStates table to 
													eliminate duplicates for all jobs
													Added Debug Print SQL Parameter
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @intErrNo 			int
DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @varUserName 		varchar(255)
DECLARE @varPassword 		varchar(255)
DECLARE @intCurrentDatabase int
DECLARE @varSql		 		varchar(8000)	/* Store SQL string to execute */
DECLARE @varProv			varchar(255)	/* Store LinkedServer Provider Name */
DECLARE @varProvider		varchar(255)	/* Store LinkedServer Provider string */
DECLARE @intSourceServerID	int
DECLARE @intDestServerID	int
DECLARE @intServerID		int
DECLARE @varDirection		varchar(10)
DECLARE @intServerAddressesID	int
DECLARE @varTableName		varchar(255)
DECLARE @varMsg				varchar(255)

DECLARE @intNextYearMode	int
DECLARE @varCamTableName	varchar(255)
DECLARE @varCamTableName2	varchar(255)


/*Get the Next Year Mode ID */
SELECT @intNextYearMode = NextYearMode
FROM mapJobsPrefs
WHERE mapJobsID = @mapJobsID


/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/* Delete the old records first */
DELETE FROM camClasses
DELETE FROM camClassesOptions
DELETE FROM cameeCoverageLevels
DELETE FROM cameeDependentRelation
DELETE FROM cameeElectionType
DELETE FROM cameeEvents
DELETE FROM cameeGender
DELETE FROM cameeMaritalStatus
DELETE FROM cameePersonStatus
DELETE FROM cameeSalutation
DELETE FROM camEmployerInfoLabel45
DELETE FROM camEmployerOrgDateLabel45
DELETE FROM camEmployerOrgLabel45
DELETE FROM camEmployers
DELETE FROM camEmployers45
DELETE FROM camEmployerSalaryLabel45
DELETE FROM camEmployersLocation
DELETE FROM camEmployersNegativesOptions
DELETE FROM camOptions
DELETE FROM camOptionsCoverageLevels
DELETE FROM camOrgFieldsValues31
DELETE FROM camPayCalendar
DELETE FROM camPayCycle
DELETE FROM camProducts
DELETE FROM camProductsCoverageLevels
DELETE FROM cameeDependentStatus
DELETE FROM camEmployerPersonStatus
DELETE FROM camEmployersLocationOptions
DELETE FROM camEmployerDependentRelation
DELETE FROM camOptionsLevels
DELETE FROM camNextYearPayCalendar
DELETE FROM camNextYearPayCycle
DELETE FROM camState

/*
DELETE
FROM	camState
WHERE	mapJobID = @mapJobsId
*/

BEGIN
	SET @varTableName = 'camState'

	SET @varSql = 
		'
		INSERT 	INTO [camState] 
				(
				[mapEmployerId],
				[mapJobId],
				[State],
				[Description]
				)
		SELECT 
				' + CAST(@mapEmployersId AS Nvarchar) + ',
				' + CAST(@mapJobsId AS Nvarchar) + ',
				S.[State],
				S.[Description]
			'
	SET @varSql = @varSql + '
		FROM 	' + @varLSPrefix + '[eeStates] AS S 
		ORDER BY
				S.[eeStatesID]
		'

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)		
END


IF @intEmployers = 1
	BEGIN
		SET	@varTableName = 'camEmployers45'
	
	
		SET @varSql = 
			'INSERT INTO [camEmployers45] 
				(
				[EmployersID],
				[ConfigID],
				[Name],
				[FEDID],
				[EmployerKey],
				[EmployerURL],
				[CurrentBenefitFlag],
				[BeneficiaryShowFlag],
				[DependentShowFlag],
				[EncryptPasswordFlag],
				[DomesticPartnerFlag],
				[AddressChangeFlag],
				[ShowPremiumCostFlag],
				[ReInstatementMaxDays],
				[NotReInstatementMaxDays],
				[HomePageMessage],
				[HomePageColor],
				[LogonSecurityFlag],
				[UniqueKey],
				[AutomaticDependentCovFlag],
				[UserIDPWDChangeFlag],
				[ForcedSeqStepFlag],
				[AddlDependentDataFlag],
				[GroupEmployerID],
				[FromEmailName],
				[FromEmailID],
				[SICCode],
				[BenefitBankType],
				[BenefitBankDescription],
				[CensusLoadUserFlag],
				[DefaultUserPwdFlag],
				[GroupEmployerTypeFlag],
				[TemplateFlag],
				[CYBenefitSummaryTemplate],
				[NYBenefitSummaryTemplate],
				[SalaryIllustrationFlag],
				[SignatureTypeFlag],
				[CurrentBenefitShowFlag],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT
				E.[EmployersID],
				E.[ConfigID],
				E.[Name],
				E.[FEDID],
				CAST(E.[EmployerKey] as int),
				E.[EmployerURL],
				E.[CurrentBenefitFlag],
				E.[BeneficiaryShowFlag],
				E.[DependentShowFlag],
				E.[EncryptPasswordFlag],
				E.[DomesticPartnerFlag],
				E.[AddressChangeFlag],
				E.[ShowPremiumCostFlag],
				E.[ReInstatementMaxDays],
				E.[NotReInstatementMaxDays],
				E.[HomePageMessage],
				E.[HomePageColor],
				E.[LogonSecurityFlag],
				E.[UniqueKey],
				E.[AutomaticDependentCovFlag],
				E.[UserIDPWDChangeFlag],
				E.[ForcedSeqStepFlag],
				E.[AddlDependentDataFlag],
				E.[GroupEmployerID],
				E.[FromEmailName],
				E.[FromEmailID],
				E.[SICCode],
				E.[BenefitBankType],
				E.[BenefitBankDescription],
				E.[CensusLoadUserFlag],
				E.[DefaultUserPwdFlag],
				E.[GroupEmployerTypeFlag],
				E.[TemplateFlag],
				E.[CYBenefitSummaryTemplate],
				E.[NYBenefitSummaryTemplate],
				E.[SalaryIllustrationFlag],
				E.[SignatureTypeFlag],
				E.[CurrentBenefitShowFlag],
				E.[DataChangeDate],
				E.[AuditLogonID] 
				'
		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[Employers] E' +					
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)


		SET	@varTableName = 'camEmployerInfoLabel45'

		SET @varSql = 
			'INSERT INTO [camEmployerInfoLabel45] 
				(
				[EmployersID],
				[InfoField1Label],
				[InfoField2Label],
				[InfoField3Label],
				[InfoField4Label],
				[InfoField5Label],
				[InfoField6Label],
				[InfoField7Label],
				[InfoField8Label],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT
				EI.[EmployersID],
				EI.[InfoField1Label],
				EI.[InfoField2Label],
				EI.[InfoField3Label],
				EI.[InfoField4Label],
				EI.[InfoField5Label],
				EI.[InfoField6Label],
				EI.[InfoField7Label],
				EI.[InfoField8Label],
				EI.[EmployerKey],
				EI.[DataChangeDate],
				EI.[AuditLogonID] 
				'
		SET @varSql = @varSql + '
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployerInfoLabel] EI ON E.EmployersID = EI.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)



		SET	@varTableName = 'camEmployerOrgDateLabel45'

		SET @varSql = 
			'INSERT INTO [camEmployerOrgDateLabel45] 
				(
				[EmployersID],
				[OrgFieldDate1Label],
				[OrgFieldDate2Label],
				[OrgFieldDate3Label],
				[OrgFieldDate4Label],
				[OrgFieldDate5Label],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT
				EOD.[EmployersID],
				EOD.[OrgFieldDate1Label],
				EOD.[OrgFieldDate2Label],
				EOD.[OrgFieldDate3Label],
				EOD.[OrgFieldDate4Label],
				EOD.[OrgFieldDate5Label],
				EOD.[EmployerKey],
				EOD.[DataChangeDate],
				EOD.[AuditLogonID] 
				'
		SET @varSql = @varSql + '
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployerOrgDateLabel] EOD ON E.EmployersID = EOD.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		

	
		SET	@varTableName = 'camEmployerOrgLabel45'

		SET @varSql = 
			'INSERT INTO [camEmployerOrgLabel45] 
				(
				[EmployersID],
				[OrgField1Label],
				[OrgField2Label],
				[OrgField3Label],
				[OrgField4Label],
				[OrgField5Label],
				[OrgField6Label],
				[OrgField7Label],
				[OrgField8Label],
				[OrgField9Label],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT
				EOL.[EmployersID],
				EOL.[OrgField1Label],
				EOL.[OrgField2Label],
				EOL.[OrgField3Label],
				EOL.[OrgField4Label],
				EOL.[OrgField5Label],
				EOL.[OrgField6Label],
				EOL.[OrgField7Label],
				EOL.[OrgField8Label],
				EOL.[OrgField9Label],
				EOL.[EmployerKey],
				EOL.[DataChangeDate],
				EOL.[AuditLogonID] 
				'
		SET @varSql = @varSql + '
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployerOrgLabel] EOL ON E.EmployersID = EOL.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		



		SET @varSql = 
			'INSERT INTO [camEmployerSalaryLabel45] 
				(
				[EmployersID],
				[Salary1Label],
				[Salary2Label],
				[Salary3Label],
				[Salary4Label],
				[Salary5Label],
				[Salary6Label],
				[Salary7Label],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT
				ESL.[EmployersID],
				ESL.[Salary1Label],
				ESL.[Salary2Label],
				ESL.[Salary3Label],
				ESL.[Salary4Label],
				ESL.[Salary5Label],
				ESL.[Salary6Label],
				ESL.[Salary7Label],
				ESL.[EmployerKey],
				ESL.[DataChangeDate],
				ESL.[AuditLogonID] 
				'
		SET @varSql = @varSql + '
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployerSalaryLabel] ESL ON E.EmployersID = ESL.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		

	
		SET @varTableName = 'camEmployers'

		SET @varSql = 
			'INSERT INTO [camEmployers] 
				(
				[EmployersID],
				[ConfigID],
				[Name],
				[FEDID],
				[EmployerKey],
				[EmployerURL],
				[CurrentBenefitFlag],
				[BeneficiaryShowFlag],
				[DependentShowFlag],
				[EncryptPasswordFlag],
				[DomesticPartnerFlag],
				[AddressChangeFlag],
				[ShowPremiumCostFlag],
				[ReInstatementMaxDays],
				[NotReInstatementMaxDays],
				[HomePageMessage],
				[HomePageColor],
				[LogonSecurityFlag],
				[UniqueKey],
				[AutomaticDependentCovFlag],
				[UserIDPWDChangeFlag],
				[ForcedSeqStepFlag],
				[AddlDependentDataFlag],
				[GroupEmployerID],
				[FromEmailName],
				[FromEmailID],
				[SICCode],
				[BenefitBankType],
				[BenefitBankDescription],
				[CensusLoadUserFlag],
				[DefaultUserPwdFlag],
				[GroupEmployerTypeFlag],
				[TemplateFlag],
				[CYBenefitSummaryTemplate],
				[NYBenefitSummaryTemplate],
				[SalaryIllustrationFlag],
				[SignatureTypeFlag],
				[CurrentBenefitShowFlag],
				[OrgField1Label],
				[OrgField2Label],
				[OrgField3Label],
				[OrgField4Label],
				[OrgField5Label],
				[OrgField6Label],
				[OrgField7Label],
				[OrgField8Label],
				[OrgField9Label],
				[OrgFieldDate1Label],
				[OrgFieldDate2Label],
				[OrgFieldDate3Label],
				[OrgFieldDate4Label],
				[OrgFieldDate5Label],
				[InfoField1Label],
				[InfoField2Label],
				[InfoField3Label],
				[InfoField4Label],
				[InfoField5Label],
				[InfoField6Label],
				[InfoField7Label],
				[InfoField8Label],
				[Salary1Label],
				[Salary2Label],
				[Salary3Label],
				[Salary4Label],
				[Salary5Label],
				[Salary6Label],
				[Salary7Label],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	
				E.[EmployersID],
				E.[ConfigID],
				E.[Name],
				E.[FEDID],
				E.[EmployerKey],
				E.[EmployerURL],
				E.[CurrentBenefitFlag],
				E.[BeneficiaryShowFlag],
				E.[DependentShowFlag],
				E.[EncryptPasswordFlag],
				E.[DomesticPartnerFlag],
				E.[AddressChangeFlag],
				E.[ShowPremiumCostFlag],
				E.[ReInstatementMaxDays],
				E.[NotReInstatementMaxDays],
				E.[HomePageMessage],
				E.[HomePageColor],
				E.[LogonSecurityFlag],
				E.[UniqueKey],
				E.[AutomaticDependentCovFlag],
				E.[UserIDPWDChangeFlag],
				E.[ForcedSeqStepFlag],
				E.[AddlDependentDataFlag],
				E.[GroupEmployerID],
				E.[FromEmailName],
				E.[FromEmailID],
				E.[SICCode],
				E.[BenefitBankType],
				E.[BenefitBankDescription],
				E.[CensusLoadUserFlag],
				E.[DefaultUserPwdFlag],
				E.[GroupEmployerTypeFlag],
				E.[TemplateFlag],
				E.[CYBenefitSummaryTemplate],
				E.[NYBenefitSummaryTemplate],
				E.[SalaryIllustrationFlag],
				E.[SignatureTypeFlag],
				E.[CurrentBenefitShowFlag],
				EL.[OrgField1Label],
				EL.[OrgField2Label],
				EL.[OrgField3Label],
				EL.[OrgField4Label],
				EL.[OrgField5Label],
				EL.[OrgField6Label],
				EL.[OrgField7Label],
				EL.[OrgField8Label],
				EL.[OrgField9Label],
				ED.[OrgFieldDate1Label],
				ED.[OrgFieldDate2Label],
				ED.[OrgFieldDate3Label],
				ED.[OrgFieldDate4Label],
				ED.[OrgFieldDate5Label],
				EI.[InfoField1Label],
				EI.[InfoField2Label],
				EI.[InfoField3Label],
				EI.[InfoField4Label],
				EI.[InfoField5Label],
				EI.[InfoField6Label],
				EI.[InfoField7Label],
				EI.[InfoField8Label],
				ES.[Salary1Label],
				ES.[Salary2Label],
				ES.[Salary3Label],
				ES.[Salary4Label],
				ES.[Salary5Label],
				ES.[Salary6Label],
				ES.[Salary7Label],
				E.[DataChangeDate],
				E.[AuditLogonID] 
				'
		SET @varSql = @varSql + '
			FROM 	camEmployers45 E
					LEFT JOIN camEmployerOrgLabel45 EL ON E.EmployersID = EL.EmployersID
					LEFT JOIN camEmployerInfoLabel45 EI ON E.EmployersID = EI.EmployersID
					LEFT JOIN camEmployerOrgDateLabel45 ED ON E.EmployersID = ED.EmployersID
					LEFT JOIN camEmployerSalaryLabel45 ES ON E.EmployersID = ES.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
		
		SET	@varSQL = '
				UPDATE	camEmployers
				SET		CurrentYearPlanStartDate = (
													SELECT 	MAX(ProductPlanStartDate)
													FROM	' + @varLSPrefix + 'Products PROD
															INNER JOIN ' + @varLSPrefix + 'Employers E ON PROD.EmployersID = E.EmployersID
													WHERE	E.EmployerKey = ''' + CAST(@mapEmployersID as varchar) + '''
													AND		ProductPlanStartDate IS NOT NULL
													AND		(ProductPlanEndDate IS NULL OR ProductPlanEndDate > GetDate())
													),
						NextYearPlanStartDate = 	(
													SELECT 	MAX(ProductPlanStartDate)
													FROM	' + @varLSPrefix + 'NextYearProducts PROD
															INNER JOIN ' + @varLSPrefix + 'Employers E ON PROD.EmployersID = E.EmployersID
													WHERE	E.EmployerKey = ''' + CAST(@mapEmployersID as varchar) + '''
													AND		ProductPlanStartDate IS NOT NULL
													AND		(ProductPlanEndDate IS NULL OR ProductPlanEndDate > GetDate())
													)'
		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)			
	END


IF @intEmployersLocation = 1
	BEGIN
		SET @varTableName = 'camEmployersLocation'

		SET @varSql = 
			'INSERT INTO [camEmployersLocation] 
				(
				[EmployersLocationID],
				[EmployersID],
				[Name],
				[Address],
				[Address2],
				[City],
				[State],
				[Zip],
				[County],
				[Country],
				[Phone],
				[Fax],
				[WebSite],
				[LocationFlag],
				[AdminEmailID],
				[AdminContactName],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				EL.[EmployersLocationID],
				EL.[EmployersID],
				EL.[Name],
				EL.[Address],
				EL.[Address2],
				EL.[City],
				EL.[State],
				EL.[Zip],
				EL.[County],
				EL.[Country],
				EL.[Phone],
				EL.[Fax],
				EL.[WebSite],
				EL.[LocationFlag],
				EL.[AdminEmailID],
				EL.[AdminContactName],
				EL.[EmployerKey],
				EL.[DataChangeDate],
				EL.[AuditLogonID]
				'
		SET @varSql = @varSql + '
			FROM 	' + @varLSPrefix + '[EmployersLocation] EL 
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + '''
			AND		EL.LocationFlag = 0'
			
		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intProducts = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearProducts'
		ELSE
			SET @varCamTableName = 'Products'

		SET @varTableName = 'camProducts'

		SET @varSql = 
			'INSERT INTO [camProducts] (
				[ProductsID],
				[eeProductTypeID],
				[EmployersID],
				[ProductName],
				[ProductLongName],
				[ProductOrder],
				[MaxProdVolumeCombinedID],
				[GuaranteedIssue],
				[GuaranteedIssueSalMultiple],
				[MaximumVolume],
				[MinimumVolume],
				[MaxVolSalMultiple],
				[SalaryTypesID],
				[RoundingSalaryRuleID],
				[RoundingVolumeRuleID],
				[RoundingCostRuleID],
				[NewHireMaxVolume],
				[NewHireMaxVolSalMultiple],
				[NewHireGI],
				[NewHireGISalMultiple],
				[EOIProcessFlag],
				[EOIStepLimitProcessFlag],
				[ProductView],
				[Prorate],
				[COBRA_Flag],
				[DependentFlag],
				[BeneficiaryFlag],
				[ShowVolumeFlag],
				[ShowDuplicateCovAmtFlag],
				[ViewCostFlag],
				[TaxBasis],
				[IsAutomatic],
				[DependentCheckFlag],
				[ApplyMaxSalaryFlag],
				[MaxSalary],
				[BaseDateForCostAgeCalculationID],
				[BaseDateForProductAvailibilityID],
				[ProductAvailibilityYears],
				[ProductStartAppFlag],
				[ProductStartDate],
				[ProductTerminationAppFlag],
				[ProductTerminationDate],
				[TaxSelectionFlag],
				[GrandFatherProductFlag],
				[ProductCampusTypeFlag],
				[BeneficiaryEmployeeFlag],
				[ProductPlanStartDate],
				[ProductPlanEndDate],
				[ConfirmationPageFlag],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[HireDateUseFlag],
				[SalaryCorridor],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 	
				PROD.[ProductsID],
				PROD.[eeProductTypeID],
				PROD.[EmployersID],
				PROD.[ProductName],
				PROD.[ProductLongName],
				PROD.[ProductOrder],
				PROD.[MaxProdVolumeCombinedID],
				PROD.[GuaranteedIssue],
				PROD.[GuaranteedIssueSalMultiple],
				PROD.[MaximumVolume],
				PROD.[MinimumVolume],
				PROD.[MaxVolSalMultiple],
				PROD.[SalaryTypesID],
				PROD.[RoundingSalaryRuleID],
				PROD.[RoundingVolumeRuleID],
				PROD.[RoundingCostRuleID],
				PROD.[NewHireMaxVolume],
				PROD.[NewHireMaxVolSalMultiple],
				PROD.[NewHireGI],
				PROD.[NewHireGISalMultiple],
				PROD.[EOIProcessFlag],
				PROD.[EOIStepLimitProcessFlag],
				PROD.[ProductView],
				PROD.[Prorate],
				PROD.[COBRA_Flag],
				PROD.[DependentFlag],
				PROD.[BeneficiaryFlag],
				PROD.[ShowVolumeFlag],
				PROD.[ShowDuplicateCovAmtFlag],
				PROD.[ViewCostFlag],
				PROD.[TaxBasis],
				PROD.[IsAutomatic],
				PROD.[DependentCheckFlag],
				PROD.[ApplyMaxSalaryFlag],
				PROD.[MaxSalary],
				PROD.[BaseDateForCostAgeCalculationID],
				PROD.[BaseDateForProductAvailibilityID],
				PROD.[ProductAvailibilityYears],
				PROD.[ProductStartAppFlag],
				PROD.[ProductStartDate],
				PROD.[ProductTerminationAppFlag],
				PROD.[ProductTerminationDate],
				PROD.[TaxSelectionFlag],
				PROD.[GrandFatherProductFlag],
				PROD.[ProductCampusTypeFlag],
				PROD.[BeneficiaryEmployeeFlag],
				PROD.[ProductPlanStartDate],
				PROD.[ProductPlanEndDate],
				PROD.[ConfirmationPageFlag],
				PROD.[SalaryEligibilityFlag],
				PROD.[SalaryMinCheckFlag],
				PROD.[SalaryEligibilityMinAmount],
				PROD.[SalaryEligibilityMinProcessFlag],
				PROD.[SalaryMaxCheckFlag],
				PROD.[SalaryEligibilityMaxAmount],
				PROD.[SalaryEligibilityMaxProcessFlag],
				PROD.[HireDateUseFlag],
				PROD.[SalaryCorridor],
				PROD.[GeneralPurposeFlag],
				PROD.[GeneralPurposeDate],
				PROD.[GeneralPurposeID],
				PROD.[GeneralPurposeString],
				PROD.[EmployerKey],
				PROD.[DataChangeDate],
				PROD.[AuditLogonID]
				' 
		SET @varSql = @varSql + '
			FROM 	' + @varLSPrefix + '[' + @varCamTableName + '] PROD
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON PROD.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intOptions = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearOptions'
		ELSE
			SET @varCamTableName = 'Options'

		SET @varTableName = 'camOptions'

		SET @varSql = 
			'INSERT INTO [camOptions] 
				(
				[OptionsID],
				[ProductsID],
				[EmployersID],
				[OptionName],
				[OptionDisplayOrder],
				[OptionProcessOrder],
				[CarriersID],
				[HomeZipEligibiltyType],
				[WorkZipEligibilityType],
				[LocationZipEligibilityType],
				[DependencyProductFlag],
				[LockInMonths],
				[LockOutMonths],
				[SalaryMultiple],
				[FlatAmount],
				[EOI_Step_Limit],
				[MaximumStep],
				[OptOutFlag],
				[GrandFatherOptionFlag],
				[PCP1Flag],
				[PCP2Flag],
				[CarrierLink],
				[CarrierLinkDescription],
				[PhysicianFindLink],
				[EmployerKey],
				[SalaryFreezeFlag],
				[CreditCostFlag],
				[AgeReduceRuleID],
				[CostAgeReduceRuleID],
				[SegmentedCoverageAmountRuleID],
				[SegmentedCoverageAmountFlag],
				[StudentAge],
				[NonStudentAge],
				[OptionStartAppFlag],
				[OptionStartDate],
				[OptionTerminationAppFlag],
				[OptionTerminationDate],
				[PolicyNumber],
				[GroupNumber],
				[SalaryEligibilityFlag],
				[SalaryMinCheckFlag],
				[SalaryEligibilityMinAmount],
				[SalaryEligibilityMinProcessFlag],
				[SalaryMaxCheckFlag],
				[SalaryEligibilityMaxAmount],
				[SalaryEligibilityMaxProcessFlag],
				[GeneralPurposeFlag],
				[GeneralPurposeDate],
				[GeneralPurposeID],
				[GeneralPurposeString],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT	
				OPT.[OptionsID],
				OPT.[ProductsID],
				OPT.[EmployersID],
				OPT.[OptionName],
				OPT.[OptionDisplayOrder],
				OPT.[OptionProcessOrder],
				OPT.[CarriersID],
				OPT.[HomeZipEligibiltyType],
				OPT.[WorkZipEligibilityType],
				OPT.[LocationZipEligibilityType],
				OPT.[DependencyProductFlag],
				OPT.[LockInMonths],
				OPT.[LockOutMonths],
				OPT.[SalaryMultiple],
				OPT.[FlatAmount],
				OPT.[EOI_Step_Limit],
				OPT.[MaximumStep],
				OPT.[OptOutFlag],
				OPT.[GrandFatherOptionFlag],
				OPT.[PCP1Flag],
				OPT.[PCP2Flag],
				OPT.[CarrierLink],
				OPT.[CarrierLinkDescription],
				OPT.[PhysicianFindLink],
				OPT.[EmployerKey],
				OPT.[SalaryFreezeFlag],
				OPT.[CreditCostFlag],
				OPT.[AgeReduceRuleID],
				OPT.[CostAgeReduceRuleID],
				OPT.[SegmentedCoverageAmountRuleID],
				OPT.[SegmentedCoverageAmountFlag],
				OPT.[StudentAge],
				OPT.[NonStudentAge],
				OPT.[OptionStartAppFlag],
				OPT.[OptionStartDate],
				OPT.[OptionTerminationAppFlag],
				OPT.[OptionTerminationDate],
				OPT.[PolicyNumber],
				OPT.[GroupNumber],
				OPT.[SalaryEligibilityFlag],
				OPT.[SalaryMinCheckFlag],
				OPT.[SalaryEligibilityMinAmount],
				OPT.[SalaryEligibilityMinProcessFlag],
				OPT.[SalaryMaxCheckFlag],
				OPT.[SalaryEligibilityMaxAmount],
				OPT.[SalaryEligibilityMaxProcessFlag],
				OPT.[GeneralPurposeFlag],
				OPT.[GeneralPurposeDate],
				OPT.[GeneralPurposeID],
				OPT.[GeneralPurposeString],
				OPT.[DataChangeDate],
				OPT.[AuditLogonID]
				'	
		SET @varSql = @varSql + '
			FROM 	' + @varLSPrefix + '[' + @varCamTableName + '] OPT
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON OPT.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intOrgFieldsValues = 1
	BEGIN
		SET @varTableName = 'camOrgFieldsValues31'

		SET @varSql = 
			'INSERT INTO [camOrgFieldsValues31] 
				(
				[OrgFieldID],
				[EmployersID],
				[OrgFieldLabel],
				[OrgFieldValue],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT	
				OFV.[OrgFieldID],
				OFV.[EmployersID],
				OFV.[OrgFieldLabel],
				OFV.[OrgFieldValue],
				OFV.[EmployerKey],
				OFV.[DataChangeDate],
				OFV.[AuditLogonID] 
				'
		SET @varSql = @varSql + ' 
			FROM 	' + @varLSPrefix + '[OrgFieldsValues] OFV
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON OFV.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intPayCycleAndCalendar = 1
	BEGIN
		SET @varTableName = 'camPayCycle'

		SELECT	@varDirection = UPPER(Direction)
		FROM	mapJobs
		WHERE	mapJobsID = @mapJobsId

		IF @intNextYearMode = 1
			BEGIN
				IF	@varDirection = 'IN'
					BEGIN
						SET @varCamTableName = 'PayCycle'
						SET @varCamTableName2 = 'PayCalendar'
					END
				ELSE
					BEGIN
						SET @varCamTableName = 'NextYearPayCycle'
						SET @varCamTableName2 = 'NextYearPayCalendar'
					END
			END
		ELSE
			BEGIN
				SET @varCamTableName = 'PayCycle'
				SET @varCamTableName2 = 'PayCalendar'
			END

		SET @varSql = 
			'INSERT INTO [camPayCycle] (
				[PayCycleID],
				[EmployersID],
				[PayCycleName],
				[NbOfPayChecks],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	
				PC.[PayCycleID],
				PC.[EmployersID],
				PC.[PayCycleName],
				PC.[NbOfPayChecks],
				PC.[EmployerKey],
				PC.[DataChangeDate],
				PC.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName + '] PC' + 
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON PC.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		


		SET @varTableName = 'camPayCalendar'

		SET @varSql = 
			'
			INSERT 	INTO [camPayCalendar] (
				[PayCalendarID],
				[PayCycleID],
				[PayrollSnapDate],
				[PayrollFeedDate],
				[PayYearDate],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT	DISTINCT
				PCAL.[PayCalendarID],
				PCAL.[PayCycleID],
				PCAL.[PayrollSnapDate],
				PCAL.[PayrollFeedDate],
				PCAL.[PayYearDate],
				PCAL.[EmployerKey],
				PCAL.[DataChangeDate],
				PCAL.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName2 + '] PCAL' +
				' INNER JOIN ' + @varLSPrefix + '[' + @varCamTableName + '] PC' + 
					' ON PCAL.PayCycleID = PC.PayCycleID' +
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON PC.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END
			

IF @intClasses = 1
	BEGIN
		SET @varTableName = 'camClasses'

		SET @varSql = 
			'INSERT INTO [camClasses] (
				[eeClassID],
				[EmployersID],
				[ClassName],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				C.[eeClassID],
				C.[EmployersID],
				C.[ClassName],
				C.[EmployerKey],
				C.[DataChangeDate],
				C.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[Classes] C' +
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON C.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intClassesOptions = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearClassesOptions'
		ELSE
			SET @varCamTableName = 'ClassesOptions'

		SET @varTableName = 'ClassesOptions'

		SET @varSql = 
			'INSERT INTO [camClassesOptions] (
				[eeClassID],
				[EmployersID],
				[ProductsID],
				[OptionsID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				CO.[eeClassID],
				CO.[EmployersID],
				CO.[ProductsID],
				CO.[OptionsID],
				CO.[EmployerKey],
				CO.[DataChangeDate],
				CO.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName + '] CO' +
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON CO.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @inteePersonStatus = 1
	BEGIN
		SET @varTableName = 'eePersonStatus'

		SET @varSql = 
			'INSERT INTO [cameePersonStatus] (
				[eePersonStatusID],
				[Description],
				[PersonStatusTypeFlag],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				PS.[eePersonStatusID],
				PS.[Description],
				PS.[PersonStatusTypeFlag],
				PS.[DataChangeDate],
				PS.[AuditLogonID] 
				'

			SET @varSql = @varSql + 
				' FROM ' + @varLSPrefix + '[eePersonStatus] PS'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intNegativesOptions = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearEmpNegOptions'
		ELSE
			SET @varCamTableName = 'EmployersNegativesOptions'

		SET @varTableName = 'EmployersNegativeOptions'

		SET @varSql = 
			'INSERT INTO [camEmployersNegativesOptions] (
				[EmployersID],
				[ProductsID],
				[OptionsID],
				[NegativeOptionsID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				NO.[EmployersID],
				NO.[ProductsID],
				NO.[OptionsID],
				NO.[NegativeOptionsID],
				NO.[EmployerKey],
				NO.[DataChangeDate],
				NO.[AuditLogonID] 
				'

			SET @varSql = @varSql + 
				' FROM ' + @varLSPrefix + '[' + @varCamTableName + '] NO' +
					' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
						' ON NO.EmployersID = E.EmployersID' + 
				' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @inteeCoverageLevels = 1
	BEGIN
		SET @varTableName = 'cameeCoverageLevels'

		SET @varSql = 
			'INSERT INTO [cameeCoverageLevels] (
				[eeCoverageLevelsID],
				[CoverageLevelDescription],
				[eeCoverageLevelOrder],
				[IncludeSpouse],
				[IncludeChild],
				[IncludeAny],
				[TotalDependents],
				[MinimumDepCount],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				CL.[eeCoverageLevelsID],
				CL.[CoverageLevelDescription],
				CL.[eeCoverageLevelOrder],
				CL.[IncludeSpouse],
				CL.[IncludeChild],
				CL.[IncludeAny],
				CL.[TotalDependents],
				CL.[MinimumDepCount],
				CL.[DataChangeDate],
				CL.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[eeCoverageLevels] CL'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @intOptionsCoverageLevels = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearOptionsCvgLevels'
		ELSE
			SET @varCamTableName = 'OptionsCoverageLevels'

		SET @varTableName = 'camOptionsCoverageLevels'

		SET @varSql = 
			'INSERT INTO [camOptionsCoverageLevels] (
				[eeCoverageLevelsID],
				[OptionsID],
				[EmployersID],
				[CoverageName],
				[CoverageDisplayOrder],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				OCL.[eeCoverageLevelsID],
				OCL.[OptionsID],
				OCL.[EmployersID],
				OCL.[CoverageName],
				OCL.[CoverageDisplayOrder],
				OCL.[EmployerKey],
				OCL.[DataChangeDate],
				OCL.[AuditLogonID] 
				'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName + '] OCL' +
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON OCL.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @inteeEvents = 1
	BEGIN
		SET @varTableName = 'cameeEvents'

		SET @varSql = 
			'
			INSERT 	INTO [cameeEvents] (
					[eeEventsID],
					[EventName],
					[ASPUrlLink],
					[NavigationBarLabel],
					[EventDefinitionFlag],
					[EventRelationFlag],
					[UseClassFlag],
					[MandatoryFlag],
					[PostEventFlag],
					[DataChangeDate],
					[AuditLogonID]
					)
			SELECT 
					EVNT.[eeEventsID],
					EE.[EmployersEventName],
					EVNT.[ASPUrlLink],
					EE.[NavigationBarLabel],
					EVNT.[EventDefinitionFlag],
					EVNT.[EventRelationFlag],
					EVNT.[UseClassFlag],
					EVNT.[MandatoryFlag],
					EVNT.[PostEventFlag],
					EVNT.[DataChangeDate],
					EVNT.[AuditLogonID]
			FROM 	' + @varLSPrefix + '[Employers] AS E' + '
					INNER JOIN ' + @varLSPrefix + '[EmployersEvents] AS EE
						ON 	EE.[EmployersID] = E.[EmployersID]
					INNER JOIN ' + @varLSPrefix + '[eeEvents] AS EVNT
						ON 	EVNT.[eeEventsID] = EE.[eeEventsID]
			WHERE 	E.[EmployerKey] = ''' + CAST(@mapEmployersID AS varchar) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeElectionType = 1
	BEGIN
		SET @varTableName = 'cameeElectionType'

		SET @varSql = 
			'INSERT INTO [cameeElectionType] (
				[eeElectionTypeID],
				[ElectionName],
				[DataChangeDate],
				[AuditLogonID] 
				)
			SELECT 
				ET.[eeElectionTypeID],
				ET.[ElectionName],
				ET.[DataChangeDate],
				ET.[AuditLogonID] 
			FROM ' + @varLSPrefix + '[eeElectionType] AS ET'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeDependentRelation = 1
	BEGIN
		SET @varTableName = 'cameeDependentRelation'

		SET @varSQL = 
			'INSERT INTO [cameeDependentRelation] (
				[eeDependentRelationID],
				[RelationShipName],
				[RelationType],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				DR.[eeDependentRelationID],
				DR.[RelationShipName],
				DR.[RelationType],
				DR.[DataChangeDate],
				DR.[AuditLogonID] 
			FROM ' + @varLSPrefix + '[eeDependentRelation] AS DR'
			
		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeGender = 1
	BEGIN
		SET @varTableName = 'cameeGender'

		SET @varSQL = 
			'INSERT INTO [cameeGender] (
				[eeGenderID],
				[GenderName],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				G.[eeGenderID],
				G.[GenderName],
				G.[DataChangeDate],
				G.[AuditLogonID]
			FROM ' + @varLSPrefix + '[eeGender] AS G'
			
		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeMaritalStatus = 1
	BEGIN
		SET @varTableName = 'cameeMaritalStatus'

		SET @varSQL = 
			'INSERT INTO [cameeMaritalStatus] 
				(
				[eeMaritalStatusID],
				[MaritalStatusName],
				[CampusFlag],
				[FederalFlag],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				MS.[eeMaritalStatusID],
				MS.[MaritalStatusName],
				MS.[CampusFlag],
				MS.[FederalFlag],
				MS.[DataChangeDate],
				MS.[AuditLogonID]
			FROM ' + @varLSPrefix + '[eeMaritalStatus] AS MS'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeSalutation = 1
	BEGIN
		SET @varTableName = 'cameeSalutation'

		SET @varSQL = 
			'INSERT INTO [cameeSalutation] (
				[eeSalutationID],
				[Description],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				S.[eeSalutationID],
				S.[Description],
				S.[DataChangeDate],
				S.[AuditLogonID]
			FROM ' + @varLSPrefix + '[eeSalutation] AS S'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @inteeDependentStatus = 1
	BEGIN
		SET @varTableName = 'cameeDependentStatus'

		SET @varSQL = 
			'INSERT INTO [cameeDependentStatus] (
				[eeDependentStatusID],
				[DependentStatusName],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				DS.[eeDependentStatusID],
				DS.[DependentStatusName],
				DS.[DataChangeDate],
				DS.[AuditLogonID]
			FROM ' + @varLSPrefix + '[eeDependentStatus] AS DS'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @intEmployerPersonStatus = 1
	BEGIN
		SET @varTableName = 'camEmployerPersonStatus'

		SET @varSQL = 
			'INSERT INTO [camEmployerPersonStatus] (
				[eePersonStatusID],
				[EmployersID],
				[PersonStatusName],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID]
				)
			SELECT 
				EPS.[eePersonStatusID],
				EPS.[EmployersID],
				EPS.[PersonStatusName],
				EPS.[EmployerKey],
				EPS.[DataChangeDate],
				EPS.[AuditLogonID]
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployerPersonStatus] EPS ON E.EmployersID = EPS.EmployersID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @intEmployersLocationOption = 1
	BEGIN
		SET @varTableName = 'camEmployersLocationOptions'

		SET @varSQL = 
			'INSERT INTO [camEmployersLocationOptions] 
				(
				[EmployersLocationID] ,
				[OptionsID] ,
				[EmployerKey] ,
				[DataChangeDate] ,
				[AuditLogonID]  
				)
			SELECT 
				ELO.[EmployersLocationID] ,
				ELO.[OptionsID] ,
				ELO.[EmployerKey] ,
				ELO.[DataChangeDate] ,
				ELO.[AuditLogonID]  
			FROM ' + @varLSPrefix + '[Employers] E
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON E.EmployersID = EL.EmployersID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocationOptions] ELO ON EL.EmployersLocationID = ELO.EmployersLocationID
			WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
		
	END

IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @intEmployerDependentRelation = 1
	BEGIN
		SET @varTableName = 'camEmployerDependentRelation'

		SET @varSQL = 
			'
			INSERT INTO [camEmployerDependentRelation] (
					[eeDependentRelationID],
					[EmployersID],
					[RelationShipName],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID]
					)
			SELECT 
					EDR.[eeDependentRelationID],
					EDR.[EmployersID],
					EDR.[RelationShipName],
					EDR.[EmployerKey],
					EDR.[DataChangeDate],
					EDR.[AuditLogonID] 
			FROM 	' + @varLSPrefix + '[Employers] E
					INNER JOIN ' + @varLSPrefix + '[EmployerDependentRelation] EDR 
						ON E.EmployersID = EDR.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


IF @intOptionsLevels = 1
	BEGIN
		IF @intNextYearMode = 1
			SET @varCamTableName = 'NextYearOptionsLevels'
		ELSE
			SET @varCamTableName = 'OptionsLevels'

		SET @varTableName = 'camOptionsLevels'

		SET @varSQL = 
			'
			INSERT	INTO camOptionsLevels(
					[OptionsLevelsID],
					[OptionsID],
					[ProductsID],
					[EmployersID],
					[LevelFlag],
					[LevelName],
					[LevelDisplayOrder],
					[LevelProcessOrder],
					[MinimumVolume],
					[MaximumVolume],
					[MaxVolSalMultiple],
					[IncrementalAmount],
					[VolumeFlag],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID]
					)
			SELECT 
					OL.[OptionsLevelsID],                                              -- [OptionsLevelsID]
					OL.[OptionsID],                                                    -- [OptionsID]
					OL.[ProductsID],                                                   -- [ProductsID]
					OL.[EmployersID],                                                  -- [EmployersID]
					OL.[LevelFlag],                                                    -- [LevelFlag]
					OL.[LevelName],                                                    -- [LevelName]
					OL.[LevelDisplayOrder],                                            -- [LevelDisplayOrder]
					OL.[LevelProcessOrder],                                            -- [LevelProcessOrder]
					OL.[MinimumVolume],                                                -- [MinimumVolume]
					OL.[MaximumVolume],                                                -- [MaximumVolume]
					OL.[MaxVolSalMultiple],                                            -- [MaxVolSalMultiple]
					OL.[IncrementalAmount],                                            -- [IncrementalAmount]
					OL.[VolumeFlag],                                                   -- [VolumeFlag]
					OL.[EmployerKey],                                                  -- [EmployerKey]
					OL.[DataChangeDate],                                               -- [DataChangeDate]
					OL.[AuditLogonID]                                                 -- [AuditLogonID]
			FROM 	' + @varLSPrefix + '[Employers] E
					INNER JOIN ' + @varLSPrefix + '[' + @varCamTableName + '] OL 
						ON OL.[EmployersID] = E.[EmployersID]
			WHERE 	E.[EmployerKey] = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)
	END


IF @intNextYearPayCycleAndCalendar = 1
	BEGIN
		SET @varTableName = 'camPayCycle'
		SET @varCamTableName = 'NextYearPayCycle'
		SET @varCamTableName2 = 'NextYearPayCalendar'

		SET @varSql = 
			'
			INSERT 	INTO [camNextYearPayCycle] (
					[PayCycleID],
					[EmployersID],
					[PayCycleName],
					[NbOfPayChecks],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID] 
				)
			SELECT	
					PC.[PayCycleID],
					PC.[EmployersID],
					PC.[PayCycleName],
					PC.[NbOfPayChecks],
					PC.[EmployerKey],
					PC.[DataChangeDate],
					PC.[AuditLogonID] 
			'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName + '] PC' + 
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON PC.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		


		SET @varSql = 
			'
			INSERT INTO [camNextYearPayCalendar] (
					[PayCalendarID],
					[PayCycleID],
					[PayrollSnapDate],
					[PayrollFeedDate],
					[PayYearDate],
					[EmployerKey],
					[DataChangeDate],
					[AuditLogonID] 
				)
			SELECT	DISTINCT
					PCAL.[PayCalendarID],
					PCAL.[PayCycleID],
					PCAL.[PayrollSnapDate],
					PCAL.[PayrollFeedDate],
					PCAL.[PayYearDate],
					PCAL.[EmployerKey],
					PCAL.[DataChangeDate],
					PCAL.[AuditLogonID] 
			'

		SET @varSql = @varSql + 
			' FROM ' + @varLSPrefix + '[' + @varCamTableName2 + '] PCAL' +
				' INNER JOIN ' + @varLSPrefix + '[' + @varCamTableName + '] PC' + 
					' ON PCAL.PayCycleID = PC.PayCycleID' +
				' INNER JOIN ' + @varLSPrefix + '[Employers] E' + 
					' ON PC.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ''' + CONVERT(varchar, @mapEmployersID) + ''''

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
	END


IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END


ERRHANDLER:

   	IF @intErrNo = 0
		BEGIN
			SET @varMsg = 'New records could not be inserted into ' + @varTableName + ' table.'

			RAISERROR(@varMsg, 16, 1)
   		END





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

