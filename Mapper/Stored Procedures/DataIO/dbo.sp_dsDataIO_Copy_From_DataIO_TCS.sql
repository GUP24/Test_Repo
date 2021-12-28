
CREATE PROCEDURE stage.sp_dsDataIO_Copy_From_DataIO_TCS
			(
				@intClientID			int,
				@intJobID 			int,
				@intJobRunLogID			int,
				@intDataSetID			int
			)


AS


/******************************************************************
Purpose :	This Procedure will handle copying test data sets from the dsDataIO tables into the 
		DataIO tables for the TCS data

Inputs  :   	intClientID  		mapEmployersID
		intJobID		mapJobsID
		intJobRunLogID	 	mapJobLoadLogID
		intDataSetID		mapDataSetID which is used to identify the test data set to be copied
	    	mapClientID
		
Returns :   	None

Authors	:	Richard W Collins	2/14/2014
		

History:	New SP documented in QC #189419

Notes:		

DECLARE	@intClientID		int
DECLARE	@intJobID		int
DECLARE	@intJobRunLogID		int
DECLARE	@intDataSetID		int

SET 	@intClientID		= 22043
SET	@intJobID 		= 3336
SET	@intJobRunLogID		= -1
SET	@intDataSetID 		= 1

EXEC sp_dsDataIO_Copy_From_DataIO_TCS @intClientID, @intJobID, @intJobRunLogID, @intDataSetID

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intDataSetID		int

	SET 	@intClientID		= 22043
	SET	@intJobID 		= 3336
	SET	@intJobRunLogID		= -1
	SET	@intDataSetID 		= 1
*/



SET	@varSPName = 'sp_dsDataIO_Copy_From_DataIO_TCS'

/***************************************************************

dsDataIOTCSDemo Copy to DataIOTCSDemo

***************************************************************/
SET 	@varLogMsg = 'dsDataIOTCSDemo Copy'


INSERT INTO DataIOTCSDemo
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeIDType
	,EmployeeFirstName
	,EmployeeMiddleName
	,EmployeeLastName
	,StreetAddress1
	,StreetAddress2
	,StreetAddress3
	,City
	,ResidenceStateProvince
	,PostalCode
	,CountryCode
	,WorkStateProvince
	,DateofBirth
	,Gender
	,MaritalStatus
	,Occupation
	,HireDate
	,EmploymentTerminationDate
	,EmploymentStatus
	,WeeklyScheduledWorkHours
	,DateofLastSalaryChange
	,AccommodatesRestrictions
	,SickPayHours
	,EmployeeTaxpayerID
	,OriginalHireDate
	,Filler29
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeIDType
	,EmployeeFirstName
	,EmployeeMiddleName
	,EmployeeLastName
	,StreetAddress1
	,StreetAddress2
	,StreetAddress3
	,City
	,ResidenceStateProvince
	,PostalCode
	,CountryCode
	,WorkStateProvince
	,DateofBirth
	,Gender
	,MaritalStatus
	,Occupation
	,HireDate
	,EmploymentTerminationDate
	,EmploymentStatus
	,WeeklyScheduledWorkHours
	,DateofLastSalaryChange
	,AccommodatesRestrictions
	,SickPayHours
	,EmployeeTaxpayerID
	,OriginalHireDate
	,Filler29
FROM dsDataIOTCSDemo
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOTCSCoverage Copy to DataIOTCSCoverage

***************************************************************/
SET 	@varLogMsg = 'dsDataIOTCSCoverage Copy'


INSERT INTO DataIOTCSCoverage
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,Product
	,Policy
	,Division
	,PolicyEligibilityGroupClass
	,Choice
	,EffectiveDateofEmployeeCoverage
	,CoverageTerminationDate
	,Earnings
	,EarningsPeriod
	,EmployeePostTaxContribution
	,Filler14
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,Product
	,Policy
	,Division
	,PolicyEligibilityGroupClass
	,Choice
	,EffectiveDateofEmployeeCoverage
	,CoverageTerminationDate
	,Earnings
	,EarningsPeriod
	,EmployeePostTaxContribution
	,Filler14
FROM dsDataIOTCSCoverage
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOTCSDeduction Copy to DataIOTCSDeduction

***************************************************************/
SET 	@varLogMsg = 'dsDataIOTCSDeduction Copy'


INSERT INTO DataIOTCSDeduction
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,DeductionType1
	,DeductionAmount1
	,DeductionPeriod1
	,DeductionType2
	,DeductionAmount2
	,DeductionPeriod2
	,DeductionType3
	,DeductionAmount3
	,DeductionPeriod3
	,DeductionType4
	,DeductionAmount4
	,DeductionPeriod4
	,DeductionType5
	,DeductionAmount5
	,DeductionPeriod5
	,DeductionType6
	,DeductionAmount6
	,DeductionPeriod6
	,DeductionType7
	,DeductionAmount7
	,DeductionPeriod7
	,DeductionType8
	,DeductionAmount8
	,DeductionPeriod8
	,Filler28
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,DeductionType1
	,DeductionAmount1
	,DeductionPeriod1
	,DeductionType2
	,DeductionAmount2
	,DeductionPeriod2
	,DeductionType3
	,DeductionAmount3
	,DeductionPeriod3
	,DeductionType4
	,DeductionAmount4
	,DeductionPeriod4
	,DeductionType5
	,DeductionAmount5
	,DeductionPeriod5
	,DeductionType6
	,DeductionAmount6
	,DeductionPeriod6
	,DeductionType7
	,DeductionAmount7
	,DeductionPeriod7
	,DeductionType8
	,DeductionAmount8
	,DeductionPeriod8
	,Filler28
FROM dsDataIOTCSDeduction
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsDataIOTCSFMLA1 Copy to DataIOTCSFMLA1

***************************************************************/
SET 	@varLogMsg = 'dsDataIOTCSFMLA1 Copy'


INSERT INTO DataIOTCSFMLA1
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeHomePhone
	,EmployeeWorkPhone
	,EmployeeWorkPhoneExtension
	,EmployeeHomeEmail
	,EmployeeWorkEmail
	,EmployeeWorkMailStreetAddress1
	,EmployeeWorkMailStreetAddress2
	,Filler11
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeHomePhone
	,EmployeeWorkPhone
	,EmployeeWorkPhoneExtension
	,EmployeeHomeEmail
	,EmployeeWorkEmail
	,EmployeeWorkMailStreetAddress1
	,EmployeeWorkMailStreetAddress2
	,Filler11
FROM dsDataIOTCSFMLA1
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

dsDataIOTCSFMLA2 Copy to DataIOTCSFMLA2

***************************************************************/
SET 	@varLogMsg = 'dsDataIOTCSFMLA2 Copy'


INSERT INTO DataIOTCSFMLA2
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeWorkMailStreetAddress3
	,EmployeeWorkCity
	,EmployeeWorkPostalCode
	,ManagerFirstName
	,ManagerMiddleName
	,ManagerLastName
	,ManagerEmail
	,ManagerPhone
	,HoursWorkedInPast12Months
	,SalaryorHourlyWageIndicator
	,WorkOnSunday
	,WorkOnMonday
	,WorkOnTuesday
	,WorkOnWednesday
	,WorkOnThursday
	,WorkOnFriday
	,WorkOnSaturday
	,DoDaysOffChangeDuringLeave
	,EmployeeJobTitle
	,OfficeName
	,ReportingGroup
	,KeyEmployee
	,Filler26
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeWorkMailStreetAddress3
	,EmployeeWorkCity
	,EmployeeWorkPostalCode
	,ManagerFirstName
	,ManagerMiddleName
	,ManagerLastName
	,ManagerEmail
	,ManagerPhone
	,HoursWorkedInPast12Months
	,SalaryorHourlyWageIndicator
	,WorkOnSunday
	,WorkOnMonday
	,WorkOnTuesday
	,WorkOnWednesday
	,WorkOnThursday
	,WorkOnFriday
	,WorkOnSaturday
	,DoDaysOffChangeDuringLeave
	,EmployeeJobTitle
	,OfficeName
	,ReportingGroup
	,KeyEmployee
	,Filler26
FROM dsDataIOTCSFMLA2
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/***************************************************************

dsdwMapRecord8 Copy to dwMapRecord8

***************************************************************/
SET 	@varLogMsg = 'dsdwMapRecord8 Copy'


INSERT INTO dwMapRecord8
(
	mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,CustomerIdentifier
	,EmployeeIdentifier
	,CompanyCode
	,RowBeginDate
	,RowBeginTime
	,AccountingCode
	,AccountingDescriptionText
	,AverageMICPEarningsAmount
	,BillingPropertyIdentifier
	,ChoiceCode
	,CommissionIndicator
	,ComponentCode
	,CostCenterCode
	,DepartmentLocationText
	,DivisionIdentifier
	,DivisionName
	,EmployeeTypeCode
	,EthnicGroupCode
	,FullTimePartTimeCode
	,FunctionalAreaDescriptionText
	,GradeCode
	,GrossBenefitAmount
	,HighestEducationLevelCode
	,HumanResourcesGeographicLocationCode
	,HumanResourcesRepName
	,LastIncreaseDate
	,LobIdentifier
	,LocationCode
	,ManagerElectronicAddressText
	,ManagerIdentifier
	,ManagerName
	,ManagerPhoneNumberText
	,NetPayableAmount
	,OccupationCode
	,OrganizationGroupIdentifier
	,PayFrequencyCode
	,PayGroupIdentifier
	,PhoneNumberText
	,PayrollEmployeeIdentifier
	,PlanCode
	,PositionEntryCode
	,ProfessionalExperienceDate
	,SectorCode
	,SubscriberIdentifier
	,SupervisorIdentifier
	,TaxLocationDescriptionText
	,TerminationCode
	,TerminationDescriptionText
	,WagePeriodIdentifier
	,WageRate
	,WalkerFunctionalAreaAddress
	,WBSCode
	,WorkersCompensationLocationCode
	,DepartmentDescriptionText
	,DivisionCode
	,JobCode
	,JobDescriptionText
	,WarehouseActionCode
	,WarehouseCurrentRowIndicator
	,WarehouseLoadTimestamp
	,AccidentStateCode
	,CaseNumberIdentifier
	,DiagnosisConditionDescriptionText
	,ElectronicAddressText
	,FacilityCode
	,FaxNumberText
	,FirstOfficeVisitDate
	,HomePhoneNumberText
	,LastHireDate
	,LastWorkedDate
	,LeaveStartDate
	,MedicalCategoryDescriptionText
	,MiddleInitialName
	,NextTreatmentDate
	,ProviderCityName
	,ProviderFaxNumberText
	,ProviderFirstGivenName
	,ProviderLastName
	,ProviderMiddleInitialName
	,ProviderPhoneNumberText
	,ProviderPostalCode
	,ProviderStateCode
	,SupervisorName
	,SupervisorPhoneNumberText
	,TaxpayerIdentifier
	,TaxpayerTypeCode
	,WorkPhoneNumberText
	,WorkedHoursQuantity
	,AnnualSalaryAmount
	,CityName
	,EmployeeAdjustedHireDate
	,EmployeeBirthDate
	,EmployeeGenderCode
	,EmployeeOriginalHireDate
	,EmployeeStatusCode
	,FirstGivenName
	,FirstLineAddress
	,LastName
	,LastPayIncreaseDate
	,MaritalStatusCode
	,MedicalPlanCode
	,OriginalBenefitDate
	,PayRate
	,PostalCode
	,SalaryClassIdentifier
	,SecondLineAddress
	,StateCode
	,STDPlanCode
	,STDStartDate
	,WorkStateCode
	,FICATaxableIdentifier
	,FullTimeEquivalentQuantity
	,HighCompensationIndicator
	,DepartmentCode
	,ProcessLevelCode
	,FTE
)
SELECT

	 mapDataChangeDate
	,@intJobID as mapJobID
	,@intJobRunLogID as mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,@intClientID as mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,CustomerIdentifier
	,EmployeeIdentifier
	,CompanyCode
	,RowBeginDate
	,RowBeginTime
	,AccountingCode
	,AccountingDescriptionText
	,AverageMICPEarningsAmount
	,BillingPropertyIdentifier
	,ChoiceCode
	,CommissionIndicator
	,ComponentCode
	,CostCenterCode
	,DepartmentLocationText
	,DivisionIdentifier
	,DivisionName
	,EmployeeTypeCode
	,EthnicGroupCode
	,FullTimePartTimeCode
	,FunctionalAreaDescriptionText
	,GradeCode
	,GrossBenefitAmount
	,HighestEducationLevelCode
	,HumanResourcesGeographicLocationCode
	,HumanResourcesRepName
	,LastIncreaseDate
	,LobIdentifier
	,LocationCode
	,ManagerElectronicAddressText
	,ManagerIdentifier
	,ManagerName
	,ManagerPhoneNumberText
	,NetPayableAmount
	,OccupationCode
	,OrganizationGroupIdentifier
	,PayFrequencyCode
	,PayGroupIdentifier
	,PhoneNumberText
	,PayrollEmployeeIdentifier
	,PlanCode
	,PositionEntryCode
	,ProfessionalExperienceDate
	,SectorCode
	,SubscriberIdentifier
	,SupervisorIdentifier
	,TaxLocationDescriptionText
	,TerminationCode
	,TerminationDescriptionText
	,WagePeriodIdentifier
	,WageRate
	,WalkerFunctionalAreaAddress
	,WBSCode
	,WorkersCompensationLocationCode
	,DepartmentDescriptionText
	,DivisionCode
	,JobCode
	,JobDescriptionText
	,WarehouseActionCode
	,WarehouseCurrentRowIndicator
	,WarehouseLoadTimestamp
	,AccidentStateCode
	,CaseNumberIdentifier
	,DiagnosisConditionDescriptionText
	,ElectronicAddressText
	,FacilityCode
	,FaxNumberText
	,FirstOfficeVisitDate
	,HomePhoneNumberText
	,LastHireDate
	,LastWorkedDate
	,LeaveStartDate
	,MedicalCategoryDescriptionText
	,MiddleInitialName
	,NextTreatmentDate
	,ProviderCityName
	,ProviderFaxNumberText
	,ProviderFirstGivenName
	,ProviderLastName
	,ProviderMiddleInitialName
	,ProviderPhoneNumberText
	,ProviderPostalCode
	,ProviderStateCode
	,SupervisorName
	,SupervisorPhoneNumberText
	,TaxpayerIdentifier
	,TaxpayerTypeCode
	,WorkPhoneNumberText
	,WorkedHoursQuantity
	,AnnualSalaryAmount
	,CityName
	,EmployeeAdjustedHireDate
	,EmployeeBirthDate
	,EmployeeGenderCode
	,EmployeeOriginalHireDate
	,EmployeeStatusCode
	,FirstGivenName
	,FirstLineAddress
	,LastName
	,LastPayIncreaseDate
	,MaritalStatusCode
	,MedicalPlanCode
	,OriginalBenefitDate
	,PayRate
	,PostalCode
	,SalaryClassIdentifier
	,SecondLineAddress
	,StateCode
	,STDPlanCode
	,STDStartDate
	,WorkStateCode
	,FICATaxableIdentifier
	,FullTimeEquivalentQuantity
	,HighCompensationIndicator
	,DepartmentCode
	,ProcessLevelCode
	,FTE
FROM dsdwMapRecord8
WHERE mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg




RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOFMLEmployee to DataIOFMLEmployee'
			WHEN 2 THEN 'Error copying dsDataIOTCSCoverage to DataIOTCSCoverage'
			WHEN 3 THEN 'Error copying dsDataIOTCSDeduction to DataIOTCSDeduction'
			WHEN 4 THEN 'Error copying dsDataIOTCSFMLA1 to DataIOTCSFMLA1'
			WHEN 5 THEN 'Error copying dsDataIOTCSFMLA2 to DataIOTCSFMLA2'
			WHEN 6 THEN 'Error copying dsdwMapRecord8 to dwMapRecord8'

		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO