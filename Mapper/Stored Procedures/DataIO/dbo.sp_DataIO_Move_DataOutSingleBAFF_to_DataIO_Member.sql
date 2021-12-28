
CREATE PROCEDURE stage.sp_DataIO_Move_DataOutSingleBAFF_to_DataIO_Member
							(
								@intClientID		int,
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intDirectionFlag	int
							)


AS


/******************************************************************
Purpose :	This Proc will populate the member demographic DataIO table(s).
			Table(s): DataIOMember, DataIOMemberAdditionalInfo, DataIOSalary

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag
		
Returns :   None

Authors	:	Bobby Viall			01/27/2011

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Move_DataOutSingleBAFF_to_DataIO_Member'


SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOMember table'

INSERT INTO	DataIOMember
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[MemberGUID]
		,[TestFlag]
		,[RelationCode]
		,[SSN]
		,[DependentOrder]
		,[BeneficiaryCode]
		,[VerificationFlag]
		,[VerificationEffectiveDate]
		,[EmploymentStatusCode]
		,[EmploymentStatusEffectiveDate]
		,[MemberStatusCode]
		,[MemberStatusEffectiveDate]
		,[ClassCode]
		,[ClassEffectiveDate]
		,[LocationCode]
		,[LocationEffectiveDate]
		,[DepartmentCode]
		,[DepartmentEffectiveDate]
		,[JobTitleCode]
		,[JobTitleEffectiveDate]
		,[OccupationCode]
		,[HoursWorkedPerWeek]
		,[PayCycleCode]
		,[PayStatusCode]
		,[PayCheckFreq]
		,[BirthDate]
		,[BirthState]
		,[HireDate]
		,[RehireDate]
		,[AdjustedHireDate]
		,[TerminationDate]
		,[RetirementDate]
		,[LOABeginDate]
		,[LOAEndDate]
		,[LOAStatusCode]
		,[LOAPayStatusCode]
		,[LTDBeginDate]
		,[LTDEndDate]
		,[DeathDate]
		,[DisabledFlag]
		,[LoginUserName]
		,[LoginPassword]
		,[GenderCode]
		,[MaritalStatusCode]
		,[NamePrefix]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast]
		,[NameSuffix]
		,[Address1]
		,[Address2]
		,[City]
		,[State]
		,[Zip]
		,[County]
		,[Country]
		,[AddressEffectiveDate]
		,[OverrideEligibilityFlag]
		,[OverrideZip]
		,[OverrideState]
		,[HomePhone]
		,[CellPhone]
		,[WorkPhone]
		,[WorkPhoneExt]
		,[Fax]
		,[Email])
SELECT	 @intJobID								-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,Mem.[mapEmployersID]					-- [ClientGroupID]
		,Mem.[EmployerKey]						-- [ClientKey]
		,Mem.[PersonsID]						-- [SubscriberID]
		,Mem.[PersonsID]						-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,'1'									-- [RelationCode]
		,Mem.[SSN]								-- [SSN]
		,NULL									-- [DependentOrder]
		,NULL									-- [BeneficiaryCode]
		,NULL									-- [VerificationFlag]
		,NULL									-- [VerificationEffectiveDate]
		,Mem.[PersonStatusID]					-- [EmploymentStatusCode]
		,NULL									-- [EmploymentStatusEffectiveDate]
		,Mem.[PersonStatusID]					-- [MemberStatusCode]
		,NULL									-- [MemberStatusEffectiveDate]
		,Mem.[ClassID]							-- [ClassCode]
		,Mem.[ClassDate]						-- [ClassEffectiveDate]
		,Mem.[LocationName]						-- [LocationCode]
		,Mem.[LocationChangeDate]				-- [LocationEffectiveDate]
		,Mem.[Department]						-- [DepartmentCode]
		,NULL									-- [DepartmentEffectiveDate]
		,Mem.[JobTitle]							-- [JobTitleCode]
		,NULL									-- [JobTitleEffectiveDate]
		,Mem.[OccupationCode]					-- [OccupationCode]
		,Mem.[HoursWorkedPerWeek]				-- [HoursWorkedPerWeek]
		,Mem.[PayCycleID]						-- [PayCycleCode]
		,NULL									-- [PayStatusCode]
		,Mem.[PayCheckFreq]						-- [PayCheckFreq]
		,Mem.[DateOfBirth]						-- [BirthDate]
		,Mem.[BirthState]						-- [BirthState]
		,Mem.[HireDate]							-- [HireDate]
		,NULL									-- [RehireDate]
		,Mem.[AdjustedHireDate]					-- [AdjustedHireDate]
		,Mem.[TerminationDate]					-- [TerminationDate]
		,Mem.[RetirementDate]					-- [RetirementDate]
		,Mem.[LOADate]							-- [LOABeginDate]
		,Mem.[LOAReturnDate]					-- [LOAEndDate]
		,NULL									-- [LOAStatusCode]
		,NULL									-- [LOAPayStatusCode]
		,Mem.[LTDDate]							-- [LTDBeginDate]
		,Mem.[LTDReturnDate]					-- [LTDEndDate]
		,Mem.[DeathDate]						-- [DeathDate]
		,Mem.[HandicapStatus]					-- [DisabledFlag]
		,Mem.[InitialUserName]					-- [LoginUserName]
		,Mem.[InitialPassword]					-- [LoginPassword]
		,Mem.[Gender]							-- [GenderCode]
		,Mem.[MaritalStatusID]					-- [MaritalStatusCode]
		,Mem.[SalutationID]						-- [NamePrefix]
		,Mem.[FirstName]						-- [NameFirst]
		,Mem.[MiddleName]						-- [NameMiddle]
		,Mem.[LastName]							-- [NameLast]
		,NULL									-- [NameSuffix]
		,Mem.[Address]							-- [Address1]
		,Mem.[Address2]							-- [Address2]
		,Mem.[City]								-- [City]
		,Mem.[State]							-- [State]
		,Mem.[ZipCode]							-- [Zip]
		,Mem.[County]							-- [County]
		,Mem.[Country]							-- [Country]
		,Mem.[AddressChangeDate]				-- [AddressEffectiveDate]
		,Mem.[OverrideEligibilityFlag]			-- [OverrideEligibilityFlag]
		,Mem.[OverrideZip]						-- [OverrideZip]
		,Mem.[OverrideState]					-- [OverrideState]
		,Mem.[HomePhone]						-- [HomePhone]
		,Mem.[CellularPhone]					-- [CellPhone]
		,Mem.[WorkPhone]						-- [WorkPhone]
		,NULL									-- [WorkPhoneExt]
		,Mem.[Fax]								-- [Fax]
		,Mem.[Email]							-- [Email]
FROM	DataOutSingleBAFFEmployees Mem
WHERE	Mem.mapEmployersID	= @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



INSERT INTO	DataIOMember
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[MemberGUID]
		,[TestFlag]
		,[RelationCode]
		,[SSN]
		,[DependentOrder]
		,[BeneficiaryCode]
		,[VerificationFlag]
		,[VerificationEffectiveDate]
		,[EmploymentStatusCode]
		,[EmploymentStatusEffectiveDate]
		,[MemberStatusCode]
		,[MemberStatusEffectiveDate]
		,[ClassCode]
		,[ClassEffectiveDate]
		,[LocationCode]
		,[LocationEffectiveDate]
		,[DepartmentCode]
		,[DepartmentEffectiveDate]
		,[JobTitleCode]
		,[JobTitleEffectiveDate]
		,[OccupationCode]
		,[HoursWorkedPerWeek]
		,[PayCycleCode]
		,[PayStatusCode]
		,[PayCheckFreq]
		,[BirthDate]
		,[BirthState]
		,[HireDate]
		,[RehireDate]
		,[AdjustedHireDate]
		,[TerminationDate]
		,[RetirementDate]
		,[LOABeginDate]
		,[LOAEndDate]
		,[LOAStatusCode]
		,[LOAPayStatusCode]
		,[LTDBeginDate]
		,[LTDEndDate]
		,[DeathDate]
		,[DisabledFlag]
		,[LoginUserName]
		,[LoginPassword]
		,[GenderCode]
		,[MaritalStatusCode]
		,[NamePrefix]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast]
		,[NameSuffix]
		,[Address1]
		,[Address2]
		,[City]
		,[State]
		,[Zip]
		,[County]
		,[Country]
		,[AddressEffectiveDate]
		,[OverrideEligibilityFlag]
		,[OverrideZip]
		,[OverrideState]
		,[HomePhone]
		,[CellPhone]
		,[WorkPhone]
		,[WorkPhoneExt]
		,[Fax]
		,[Email])
SELECT	 @intJobID								-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,Mem.[mapEmployersID]					-- [ClientGroupID]
		,Mem.[EmployerKey]						-- [ClientKey]
		,Mem.[PersonsID]						-- [SubscriberID]
		,Mem.[DependentsID]						-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,'1'									-- [RelationCode]
		,Mem.[DependentSSN]						-- [SSN]
		,CASE	Mem.[DependentRelationID]		-- [DependentOrder]
			WHEN 2	THEN '7'
			WHEN 8	THEN '8'
			WHEN 1	THEN '18'
			ELSE '0'
		 END
		,Mem.[IsBeneficiary]					-- [BeneficiaryCode]
		,NULL									-- [VerificationFlag]
		,NULL									-- [VerificationEffectiveDate]
		,NULL									-- [EmploymentStatusCode]
		,NULL									-- [EmploymentStatusEffectiveDate]
		,NULL									-- [MemberStatusCode]
		,NULL									-- [MemberStatusEffectiveDate]
		,NULL									-- [ClassCode]
		,NULL									-- [ClassEffectiveDate]
		,NULL									-- [LocationCode]
		,NULL									-- [LocationEffectiveDate]
		,NULL									-- [DepartmentCode]
		,NULL									-- [DepartmentEffectiveDate]
		,NULL									-- [JobTitleCode]
		,NULL									-- [JobTitleEffectiveDate]
		,NULL									-- [OccupationCode]
		,NULL									-- [HoursWorkedPerWeek]
		,NULL									-- [PayCycleCode]
		,NULL									-- [PayStatusCode]
		,NULL									-- [PayCheckFreq]
		,Mem.[DateOfBirth]						-- [BirthDate]
		,NULL									-- [BirthState]
		,NULL									-- [HireDate]
		,NULL									-- [RehireDate]
		,NULL									-- [AdjustedHireDate]
		,NULL									-- [TerminationDate]
		,NULL									-- [RetirementDate]
		,NULL									-- [LOABeginDate]
		,NULL									-- [LOAEndDate]
		,NULL									-- [LOAStatusCode]
		,NULL									-- [LOAPayStatusCode]
		,NULL									-- [LTDBeginDate]
		,NULL									-- [LTDEndDate]
		,Mem.[DeathDate]						-- [DeathDate]
		,NULL									-- [DisabledFlag]
		,NULL									-- [LoginUserName]
		,NULL									-- [LoginPassword]
		,Mem.[Gender]							-- [GenderCode]
		,Mem.[MaritalStatusID]					-- [MaritalStatusCode]
		,Mem.[SalutationID]						-- [NamePrefix]
		,Mem.[FirstName]						-- [NameFirst]
		,Mem.[MiddleName]						-- [NameMiddle]
		,Mem.[LastName]							-- [NameLast]
		,Mem.[NameSuffix]						-- [NameSuffix]
		,Mem.[Address]							-- [Address1]
		,Mem.[Address2]							-- [Address2]
		,Mem.[City]								-- [City]
		,Mem.[State]							-- [State]
		,Mem.[ZipCode]							-- [Zip]
		,Mem.[County]							-- [County]
		,Mem.[Country]							-- [Country]
		,NULL									-- [AddressEffectiveDate]
		,NULL									-- [OverrideEligibilityFlag]
		,NULL									-- [OverrideZip]
		,NULL									-- [OverrideState]
		,Mem.[HomePhone]						-- [HomePhone]
		,NULL									-- [CellPhone]
		,Mem.[WorkPhone]						-- [WorkPhone]
		,NULL									-- [WorkPhoneExt]
		,NULL									-- [Fax]
		,NULL									-- [Email]
FROM	DataOutSingleBAFFDependents Mem
WHERE	Mem.mapEmployersID	= @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOMemberAdditionalInfo table'

INSERT INTO	DataIOMemberAdditionalInfo
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[SeniorityDate]
		,[TerminationReason]
		,[TerminationCode]
		,[LastDayWorked]
		,[RegionCode]
		,[RegionChangeDate]
		,[PersonalDays]
		,[Holidays]
		,[Vacation]
		,[PaidTimeOff]
		,[SickTime]
		,[BusinessUnitCode]
		,[BusinessUnitChangeDate]
		,[FullTimeStudentFlag]
		,[FullTimeStudentVerificationDate]
		,[EthnicCode]
		,[CitizenshipStatus]
		,[HealthRelatedCode]
		,[TobaccoUserFlag]
		,[Height]
		,[Weight]
		,[MailingAddress1]
		,[MailingAddress2]
		,[MailingCity]
		,[MailingState]
		,[MailingZip]
		,[MailingCounty]
		,[MailingCountry]
		,[HomePhone2]
		,[CellPhone2]
		,[WorkPhone2]
		,[WorkPhone2Ext]
		,[Fax2]
		,[Email2]
		,[SchoolName]
		,[SchoolAddress1]
		,[SchoolAddress2]
		,[SchoolCity]
		,[SchoolState]
		,[SchoolZip]
		,[SchoolPhone]
		,[CustodialFlag]
		,[ResponsiblePersonCode]
		,[CustodialFirstName]
		,[CustodialLastName]
		,[CustodialAddress1]
		,[CustodialAddress2]
		,[CustodialCity]
		,[CustodialState]
		,[CustodialZip]
		,[CustodialPhone]
		,[AutoEnrollFlag]
		,[ImportTypeCode]
		,[ImportOptionCode])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'MA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[mapEmployersID]		-- [ClientGroupID]
		,Mem.[EmployerKey]			-- [ClientKey]
		,Mem.[PersonsID]			-- [SubscriberID]
		,Mem.[PersonsID]			-- [MemberID]	
		
		,NULL						-- [SeniorityDate]
		,Mem.[TerminationReason]	-- [TerminationReason]
		,NULL						-- [TerminationCode]
		,NULL						-- [LastDayWorked]
		,NULL						-- [RegionCode]
		,NULL						-- [RegionChangeDate]
		,NULL						-- [PersonalDays]
		,NULL						-- [Holidays]
		,NULL						-- [Vacation]
		,NULL						-- [PaidTimeOff]
		,NULL						-- [SickTime]
		,NULL						-- [BusinessUnitCode]
		,NULL						-- [BusinessUnitChangeDate]
		,NULL						-- [FullTimeStudentFlag]
		,NULL						-- [FullTimeStudentVerificationDate]
		,Emp.[EthnicCode]			-- [EthnicCode]
		,Emp.[CitizenshipStatus]	-- [CitizenshipStatus]
		,Emp.[HealthRelatedCode]	-- [HealthRelatedCode]
		,NULL						-- [TobaccoUserFlag]
		,Emp.[Height]				-- [Height]
		,Emp.[Weight]				-- [Weight]
		,Emp.[MailingAddress]		-- [MailingAddress1]
		,Emp.[MailingAddress1]		-- [MailingAddress2]
		,Emp.[MailingCity]			-- [MailingCity]
		,Emp.[MailingState]			-- [MailingState]
		,Emp.[MailingZip]			-- [MailingZip]
		,Emp.[MailingCounty]		-- [MailingCounty]
		,Emp.[MailingCountry]		-- [MailingCountry]
		,NULL						-- [HomePhone2]
		,NULL						-- [CellPhone2]
		,NULL						-- [WorkPhone2]
		,NULL						-- [WorkPhone2Ext]
		,NULL						-- [Fax2]
		,NULL						-- [Email2]
		,NULL						-- [SchoolName]
		,NULL						-- [SchoolAddress]
		,NULL						-- [SchoolAddress1]
		,NULL						-- [SchoolCity]
		,NULL						-- [SchoolState]
		,NULL						-- [SchoolZip]
		,NULL						-- [SchoolPhone]
		,NULL						-- [CustodialFlag]
		,NULL						-- [ResponsiblePersonCode]
		,NULL						-- [CustodialFirstName]
		,NULL						-- [CustodialLastName]
		,NULL						-- [CustodialAddress]
		,NULL						-- [CustodialAddress1]
		,NULL						-- [CustodialCity]
		,NULL						-- [CustodialState]
		,NULL						-- [CustodialZip]
		,NULL						-- [CustodialPhone]
		,NULL						-- [AutoEnrollFlag]
		,NULL						-- [ImportTypeCode]
		,NULL						-- [ImportOptionCode]
FROM	DataOutSingleBAFFEmployees Mem
LEFT JOIN DataOutSingleBAFFEmployeeAdditionalInformation Emp
	ON	Mem.PersonsID		= Emp.PersonsID
WHERE	Mem.mapEmployersID	= @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOMemberAdditionalInfo table'

INSERT INTO	DataIOMemberAdditionalInfo
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[SeniorityDate]
		,[TerminationReason]
		,[TerminationCode]
		,[LastDayWorked]
		,[RegionCode]
		,[RegionChangeDate]
		,[PersonalDays]
		,[Holidays]
		,[Vacation]
		,[PaidTimeOff]
		,[SickTime]
		,[BusinessUnitCode]
		,[BusinessUnitChangeDate]
		,[FullTimeStudentFlag]
		,[FullTimeStudentVerificationDate]
		,[EthnicCode]
		,[CitizenshipStatus]
		,[HealthRelatedCode]
		,[TobaccoUserFlag]
		,[Height]
		,[Weight]
		,[MailingAddress1]
		,[MailingAddress2]
		,[MailingCity]
		,[MailingState]
		,[MailingZip]
		,[MailingCounty]
		,[MailingCountry]
		,[HomePhone2]
		,[CellPhone2]
		,[WorkPhone2]
		,[WorkPhone2Ext]
		,[Fax2]
		,[Email2]
		,[SchoolName]
		,[SchoolAddress1]
		,[SchoolAddress2]
		,[SchoolCity]
		,[SchoolState]
		,[SchoolZip]
		,[SchoolPhone]
		,[CustodialFlag]
		,[ResponsiblePersonCode]
		,[CustodialFirstName]
		,[CustodialLastName]
		,[CustodialAddress1]
		,[CustodialAddress2]
		,[CustodialCity]
		,[CustodialState]
		,[CustodialZip]
		,[CustodialPhone]
		,[AutoEnrollFlag]
		,[ImportTypeCode]
		,[ImportOptionCode])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'MA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[mapEmployersID]		-- [ClientGroupID]
		,Mem.[EmployerKey]			-- [ClientKey]
		,Mem.[PersonsID]			-- [SubscriberID]
		,Mem.[DependentsID]			-- [MemberID]	
		
		,NULL						-- [SeniorityDate]
		,NULL						-- [TerminationReason]
		,NULL						-- [TerminationCode]
		,NULL						-- [LastDayWorked]
		,NULL						-- [RegionCode]
		,NULL						-- [RegionChangeDate]
		,NULL						-- [PersonalDays]
		,NULL						-- [Holidays]
		,NULL						-- [Vacation]
		,NULL						-- [PaidTimeOff]
		,NULL						-- [SickTime]
		,NULL						-- [BusinessUnitCode]
		,NULL						-- [BusinessUnitChangeDate]
		,NULL						-- [FullTimeStudentFlag]
		,NULL						-- [FullTimeStudentVerificationDate]
		,NULL						-- [EthnicCode]
		,NULL						-- [CitizenshipStatus]
		,Emp.[HealthRelatedCode]	-- [HealthRelatedCode]
		,NULL						-- [TobaccoUserFlag]
		,Emp.[Height]				-- [Height]
		,Emp.[Weight]				-- [Weight]
		,Emp.[MailAddress]			-- [MailingAddress1]
		,Emp.[MailAddress1]			-- [MailingAddress2]
		,Emp.[MailCity]				-- [MailingCity]
		,Emp.[MailState]			-- [MailingState]
		,Emp.[MailZip]				-- [MailingZip]
		,Emp.[MailCounty]			-- [MailingCounty]
		,Emp.[MailCountry]			-- [MailingCountry]
		,NULL						-- [HomePhone2]
		,NULL						-- [CellPhone2]
		,NULL						-- [WorkPhone2]
		,NULL						-- [WorkPhone2Ext]
		,NULL						-- [Fax2]
		,NULL						-- [Email2]
		,Emp.[SchoolName]			-- [SchoolName]
		,Emp.[SchoolAddress]		-- [SchoolAddress]
		,Emp.[SchoolAddress1]		-- [SchoolAddress1]
		,Emp.[SchoolCity]			-- [SchoolCity]
		,Emp.[SchoolState]			-- [SchoolState]
		,Emp.[SchoolZip]			-- [SchoolZip]
		,Emp.[SchoolPhone]			-- [SchoolPhone]
		,Emp.[CustodialFlag]		-- [CustodialFlag]
		,Emp.[ResponsiblePersonCode]-- [ResponsiblePersonCode]
		,Emp.[CustodialFirstName]	-- [CustodialFirstName]
		,Emp.[CustodialLastName]	-- [CustodialLastName]
		,Emp.[CustodialAddress]		-- [CustodialAddress]
		,Emp.[CustodialAddress1]	-- [CustodialAddress1]
		,Emp.[CustodialCity]		-- [CustodialCity]
		,Emp.[CustodialState]		-- [CustodialState]
		,Emp.[CustodialZip]			-- [CustodialZip]
		,Emp.[CustodialPhone]		-- [CustodialPhone]
		,NULL						-- [AutoEnrollFlag]
		,NULL						-- [ImportTypeCode]
		,NULL						-- [ImportOptionCode]
FROM	DataOutSingleBAFFDependents Mem
LEFT JOIN DataOutSingleBAFFDependentAdditionalInfo Emp
	ON	Mem.DependentsID	= Emp.DependentsID
WHERE	Mem.mapEmployersID	= @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	

/*
-- *** Annual Salary *** --
SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOSalary table for Annual Salary '

INSERT INTO	DataIOSalary
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[NextYearRecordFlag]
		,[SalaryName]
		,[SalaryValue]
		,[SalaryBeginDate]
		,[SalaryEndDate]
		,[SalaryPaidDate])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'SA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]
		,Mem.[PrimaryUserID]		-- [SubscriberID]
		,Mem.[UserID]				-- [MemberID]
		
		,0							-- [NextYearRecordFlag]
		,'annualSalary'				-- [SalaryName]
		,Cmp.[annualSalary]			-- [SalaryValue]
		,Cmp.[EffectiveDate]		-- [SalaryBeginDate]
		,CASE						-- [SalaryEndDate]
			WHEN	CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
			ELSE	Cmp.[terminationDate]
		 END
		,NULL						-- [SalaryPaidDate]
FROM	bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
	ON	Mem.userID			= Cmp.userID
	AND CAST(IsNull(Cmp.removedDate,'1/1/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE	Mem.mapClientID		= @intClientID
	AND	Mem.UserID			IS NOT NULL
	AND	Cmp.annualSalary	IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
	


-- *** Benefit Base Salary *** --
SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOSalary table for Benefit Base Salary '

INSERT INTO DataIOSalary
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[NextYearRecordFlag]
		,[SalaryName]
		,[SalaryValue]
		,[SalaryBeginDate]
		,[SalaryEndDate]
		,[SalaryPaidDate])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'SA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]
		,Mem.[PrimaryUserID]		-- [SubscriberID]
		,Mem.[UserID]				-- [MemberID]
		
		,0							-- [NextYearRecordFlag]
		,'benefitBaseSalary'		-- [SalaryName]
		,Cmp.[benefitBaseSalary]	-- [SalaryValue]
		,Cmp.[EffectiveDate]		-- [SalaryBeginDate]
		,CASE						-- [SalaryEndDate]
			WHEN	CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
			ELSE	Cmp.[terminationDate]
		 END
		,NULL						-- [SalaryPaidDate]
FROM	bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
	ON	Mem.userID				= Cmp.userID
	AND CAST(IsNull(Cmp.removedDate,'1/1/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE	Mem.mapClientID			= @intClientID
	AND	Mem.UserID				IS NOT NULL
	AND	Cmp.benefitBaseSalary	IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	


-- *** Hourly Rate *** --
SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOSalary table for Hourly Rate '

INSERT INTO DataIOSalary
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[NextYearRecordFlag]
		,[SalaryName]
		,[SalaryValue]
		,[SalaryBeginDate]
		,[SalaryEndDate]
		,[SalaryPaidDate])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'SA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]
		,Mem.[PrimaryUserID]		-- [SubscriberID]
		,Mem.[UserID]				-- [MemberID]
		
		,0							-- [NextYearRecordFlag]
		,'hourlyRate'				-- [SalaryName]
		,Cmp.[hourlyRate]			-- [SalaryValue]
		,Cmp.[EffectiveDate]		-- [SalaryBeginDate]
		,CASE						-- [SalaryEndDate]
			WHEN	CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
			ELSE	Cmp.[terminationDate]
		 END
		,NULL						-- [SalaryPaidDate]
FROM	bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
	ON	Mem.userID			= Cmp.userID
	AND CAST(IsNull(Cmp.removedDate,'1/1/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE	Mem.mapClientID		= @intClientID
	AND	Mem.UserID			IS NOT NULL
	AND	Cmp.hourlyRate		IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	


-- *** Hourly Rate 2 *** --
SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOSalary table for Hourly Rate 2 '

INSERT INTO DataIOSalary
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[NextYearRecordFlag]
		,[SalaryName]
		,[SalaryValue]
		,[SalaryBeginDate]
		,[SalaryEndDate]
		,[SalaryPaidDate])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'SA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]
		,Mem.[PrimaryUserID]		-- [SubscriberID]
		,Mem.[UserID]				-- [MemberID]
		
		,0							-- [NextYearRecordFlag]
		,'hourlyRate2'				-- [SalaryName]
		,Cmp.[hourlyRate2]			-- [SalaryValue]
		,Cmp.[EffectiveDate]		-- [SalaryBeginDate]
		,CASE						-- [SalaryEndDate]
			WHEN	CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
			ELSE	Cmp.[terminationDate]
		 END
		,NULL						-- [SalaryPaidDate]
FROM	bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
	ON	Mem.userID			= Cmp.userID
	AND CAST(IsNull(Cmp.removedDate,'1/1/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE	Mem.mapClientID		= @intClientID
	AND	Mem.UserID			IS NOT NULL
	AND	Cmp.hourlyRate2		IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	


-- *** Hourly Rate 3 *** --
SET		@varLogMsg = 'Move DataOutSingleBAFF data into the DataIOSalary table for Hourly Rate 3 '

INSERT INTO DataIOSalary
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[NextYearRecordFlag]
		,[SalaryName]
		,[SalaryValue]
		,[SalaryBeginDate]
		,[SalaryEndDate]
		,[SalaryPaidDate])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,'SA'						-- [mapRecordType]
		,NULL						-- [mapActionCode]
		,NULL						-- [mapErrorCode]
		,Mem.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]
		,Mem.[PrimaryUserID]		-- [SubscriberID]
		,Mem.[UserID]				-- [MemberID]
		
		,0							-- [NextYearRecordFlag]
		,'hourlyRate3'				-- [SalaryName]
		,Cmp.[hourlyRate3]			-- [SalaryValue]
		,Cmp.[EffectiveDate]		-- [SalaryBeginDate]
		,CASE						-- [SalaryEndDate]
			WHEN	CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
			ELSE	Cmp.[terminationDate]
		 END
		,NULL						-- [SalaryPaidDate]
FROM	bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
	ON	Mem.userID			= Cmp.userID
	AND CAST(IsNull(Cmp.removedDate,'1/1/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE	Mem.mapClientID		= @intClientID
	AND	Mem.UserID			IS NOT NULL
	AND	Cmp.hourlyRate3		IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	
*/	
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem inserting DataIOMember records. '
			WHEN 2 THEN 'Error - There was a problem inserting DataIOMemberAdditionalInfo records. '
			WHEN 3 THEN 'Error - There was a problem inserting DataIOSalary - Annual Salary records. '
			WHEN 4 THEN 'Error - There was a problem inserting DataIOSalary - Benefit Base Salary records. '
			WHEN 5 THEN 'Error - There was a problem inserting DataIOSalary - Hourly Rate 1 records. '
			WHEN 6 THEN 'Error - There was a problem inserting DataIOSalary - Hourly Rate 2 records. '
			WHEN 7 THEN 'Error - There was a problem inserting DataIOSalary - Hourly Rate 3 records. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO