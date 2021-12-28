
CREATE PROCEDURE stage.sp_dsDataIO_Copy_From_DataIO_bSwift
			(
				@intClientID			int,
				@intJobID 			int,
				@intJobRunLogID			int,
				@intDataSetID			int
			)


AS


/******************************************************************
Purpose :	This Procedure will handle copying test data sets from the dsDataIO tables into the 
		DataIO tables for the bSwift data - Note DataIOMember is handled in the BAS stored procedure
		sp_dsDataIO_Copy_From_DataIO_BAS

Inputs  :   	intClientID  		mapEmployersID
		intJobID		mapJobsID
		intJobRunLogID	 	mapJobLoadLogID
		intDataSetID		mapDataSetID which is used to identify the test data set to be copied
	    	mapClientID
		
Returns :   	None

Authors	:	Richard W Collins	3/19/2014
		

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

EXEC sp_dsDataIO_Copy_From_DataIO_bSwift @intClientID, @intJobID, @intJobRunLogID, @intDataSetID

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



SET	@varSPName = 'sp_dsDataIO_Copy_From_DataIO_bSwift'




/***************************************************************

dsDataIOClientDivision Copy to DataIOClientDivision

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientDivision Copy'


INSERT INTO DataIOClientDivision
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[DivisionID] 
	,[DivisionName] 
	,[DivisionShortName] 
	,[DivisionCode] 
	,[DivisionSubCode1] 
	,[DivisionSubCode2] 
	,[DivisionSubCode3]
	,[InactiveYN])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[DivisionID] 
	,[DivisionName] 
	,[DivisionShortName] 
	,[DivisionCode] 
	,[DivisionSubCode1] 
	,[DivisionSubCode2] 
	,[DivisionSubCode3] 
	,[InactiveYN]
FROM dsDataIOClientDivision 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClientLocation Copy to DataIOClientLocation

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientLocation Copy'


INSERT INTO DataIOClientLocation
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[LocationID] 
	,[LocationName] 
	,[LocationShortName] 
	,[LocationCode] 
	,[LocationSubCode1] 
	,[LocationSubCode2] 
	,[LocationSubCode3] 
	,[LocationSubCode4] 
	,[LocationSubCode5] 
	,[LocationSubCode6]
	,[InactiveYN])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[LocationID] 
	,[LocationName] 
	,[LocationShortName] 
	,[LocationCode] 
	,[LocationSubCode1] 
	,[LocationSubCode2] 
	,[LocationSubCode3] 
	,[LocationSubCode4] 
	,[LocationSubCode5] 
	,[LocationSubCode6] 
	,[InactiveYN]
FROM dsDataIOClientLocation 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClientDepartment Copy to DataIOClientDepartment

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientDepartment Copy'


INSERT INTO DataIOClientDepartment
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[DepartmentID] 
	,[DepartmentName] 
	,[DepartmentShortName] 
	,[DepartmentCode] 
	,[DepartmentSubCode1] 
	,[DepartmentSubCode2] 
	,[DepartmentSubCode3]
	,[InactiveYN])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[DepartmentID] 
	,[DepartmentName] 
	,[DepartmentShortName] 
	,[DepartmentCode] 
	,[DepartmentSubCode1] 
	,[DepartmentSubCode2] 
	,[DepartmentSubCode3] 
	,[InactiveYN]
FROM dsDataIOClientDepartment 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClientBenefitClass Copy to DataIOClientBenefitClass

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientBenefitClass Copy'


INSERT INTO DataIOClientBenefitClass
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[BenefitClassID] 
	,[BenefitClassName] 
	,[BenefitClassDescription] 
	,[BenefitEligibleYN]
	,[ImportCode])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[BenefitClassID] 
	,[BenefitClassName] 
	,[BenefitClassDescription] 
	,[BenefitEligibleYN] 
	,[ImportCode]
FROM dsDataIOClientBenefitClass 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClientBenefitPlan Copy to DataIOClientBenefitPlan

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientBenefitPlan Copy'


INSERT INTO DataIOClientBenefitPlan
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[PlanID] 
	,[BenefitPlanTypeID] 
	,[PlanName] 
	,[PlanAbbreviation] 
	,[InternalName] 
	,[PlanNumber] 
	,[COBRANumber] 
	,[RxNumber] 
	,[VendorID] 
	,[Group] 
	,[Group2] 
	,[Group3] 
	,[Group4] 
	,[Group5] 
	,[DeductionCode] 
	,[DeductionCode2] 
	,[DeductionCode3] 
	,[Branch] 
	,[Branch2] 
	,[Branch3] 
	,[Branch4] 
	,[Branch5] 
	,[OtherBenefit] 
	,[EnrollmentTypeLV] 
	,[CoordinateBenefitsYN] 
	,[WaivePlan]
	,[ImportCode])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[TestFlag] 
	,[PlanID] 
	,[BenefitPlanTypeID] 
	,[PlanName] 
	,[PlanAbbreviation] 
	,[InternalName] 
	,[PlanNumber] 
	,[COBRANumber] 
	,[RxNumber] 
	,[VendorID] 
	,[Group] 
	,[Group2] 
	,[Group3] 
	,[Group4] 
	,[Group5] 
	,[DeductionCode] 
	,[DeductionCode2] 
	,[DeductionCode3] 
	,[Branch] 
	,[Branch2] 
	,[Branch3] 
	,[Branch4] 
	,[Branch5] 
	,[OtherBenefit] 
	,[EnrollmentTypeLV] 
	,[CoordinateBenefitsYN] 
	,[WaivePlan] 
	,[ImportCode]
FROM dsDataIOClientBenefitPlan 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOClientBusinessUnit Copy to DataIOClientBusinessUnit

***************************************************************/
SET 	@varLogMsg = 'dsDataIOClientBusinessUnit Copy'


INSERT INTO DataIOClientBusinessUnit
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     --,mapRecordType
     --,mapActionCode
     ,mapErrorCode
 	,[ClientGroupID]
	,[ClientKey]    	
	,[TestFlag] 
	,[BusinessUnitID] 
	,[BusinessUnitName] 
	,[BusinessUnitShortName] 
	,[BusinessUnitCode] 
	,[BusinessUnitSubCode1] 
	,[BusinessUnitSubCode2] 
	,[BusinessUnitSubCode3] 
	,[BusinessUnitSubCode4] 
	,[BusinessUnitSubCode5] 
	,[BusinessUnitSubCode6]
	,[InactiveYN])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
  -- ,mapRecordType
   --,mapActionCode
   ,mapErrorCode
	,[ClientGroupID]
	,[ClientKey]
	,[TestFlag] 
	,[BusinessUnitID] 
	,[BusinessUnitName] 
	,[BusinessUnitShortName] 
	,[BusinessUnitCode] 
	,[BusinessUnitSubCode1] 
	,[BusinessUnitSubCode2] 
	,[BusinessUnitSubCode3] 
	,[BusinessUnitSubCode4] 
	,[BusinessUnitSubCode5] 
	,[BusinessUnitSubCode6] 
	,[InactiveYN]
FROM dsDataIOClientBusinessUnit 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberAdditionalInfo Copy to DataIOMemberAdditionalInfo

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberAdditionalInfo Copy'


INSERT INTO DataIOMemberAdditionalInfo
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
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
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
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
	,[ImportOptionCode]
FROM dsDataIOMemberAdditionalInfo 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOSalary Copy to DataIOSalary

***************************************************************/
SET 	@varLogMsg = 'dsDataIOSalary Copy'


INSERT INTO DataIOSalary
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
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
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[NextYearRecordFlag] 
	,[SalaryName] 
	,[SalaryValue] 
	,[SalaryBeginDate] 
	,[SalaryEndDate] 
	,[SalaryPaidDate]
FROM dsDataIOSalary 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberCustomHR Copy to DataIOMemberCustomHR

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberCustomHR Copy'


INSERT INTO DataIOMemberCustomHR
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue]
	,[savedDateTime])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime]
FROM dsDataIOMemberCustomHR 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberCustomBenefit Copy to DataIOMemberCustomBenefit

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberCustomBenefit Copy'


INSERT INTO DataIOMemberCustomBenefit
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue]
	,[savedDateTime])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime]
FROM dsDataIOMemberCustomBenefit 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberCustomEmployment Copy to DataIOMemberCustomEmployment

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberCustomEmployment Copy'


INSERT INTO DataIOMemberCustomEmployment
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime]
FROM dsDataIOMemberCustomEmployment 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberCustomDemographic Copy to DataIOMemberCustomDemographic

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberCustomDemographic Copy'


INSERT INTO DataIOMemberCustomDemographic
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[MemberID] 
	,[fieldID] 
	,[fieldName] 
	,[Answer] 
	,[DropDownNumericValue] 
	,[savedDateTime]
FROM dsDataIOMemberCustomDemographic 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberBusinessUnit Copy to DataIOMemberBusinessUnit

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberBusinessUnit Copy'


INSERT INTO DataIOMemberBusinessUnit
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     --,mapRecordType
     ,mapActionCode
     ,mapErrorCode
        ,[ClientGroupID]
	,[ClientKey] 
	,[MemberID] 
	,[MemberBusinessUnitID] 
	,[BusinessUnitID] 
	,[EffectiveDate]
	,[TerminationDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
 --  ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	,[ClientGroupID]
	,[ClientKey] 
	,[MemberID] 
	,[MemberBusinessUnitID] 
	,[BusinessUnitID] 
	,[EffectiveDate] 
	,[TerminationDate]
FROM dsDataIOMemberBusinessUnit 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



/***************************************************************

dsDataIOMemberRegion Copy to DataIOMemberRegion

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberRegion Copy'


INSERT INTO DataIOMemberRegion
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
    -- ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
        ,[ClientGroupID]
	,[ClientKey] 
	,[MemberID] 
	,[MemberRegionID] 
	,[RegionID] 
	,[EffectiveDate] 
	,[TerminationDate])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
  -- ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	,[ClientGroupID]
	,[ClientKey] 
	,[MemberID] 
	,[MemberRegionID] 
	,[RegionID] 
	,[EffectiveDate] 
	,[TerminationDate]
FROM dsDataIOMemberRegion 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  





/***************************************************************

dsDataIOMemberCoverage Copy to DataIOMemberCoverage

***************************************************************/
SET 	@varLogMsg = 'dsDataIOMemberCoverage Copy'


INSERT INTO DataIOMemberCoverage
(
    mapJobID
     ,mapJobRunLogID
     ,mapDirectionFlag
     ,mapSystemID
     ,mapClientID
     ,mapRecordType
     ,mapActionCode
     ,mapErrorCode
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[EnrollID] 
	,[NextYearCoverageFlag] 
	,[PendingCoverageFlag] 
	,[EnrollmentStatusCode] 
	,[BenefitID] 
	,[PlanID] 
	,[TierID] 
	,[SignatureDate] 
	,[CoverageBeginDate] 
	,[CoverageChangeDate] 
	,[CoverageCostChangeDate] 
	,[CoverageEndDate] 
	,[AssignmentDate] 
	,[TerminationAssignmentDate] 
	,[EventDate] 
	,[EventName] 
	,[ElectionTypeCode] 
	,[TaxFlag] 
	,[PayPeriodCost1] 
	,[PayPeriodCost2] 
	,[SubscriberCost] 
	,[EmployerCost] 
	,[MonthlyPremium] 
	,[CoverageAmount1] 
	,[CoverageAmount2] 
	,[VolumeAge] 
	,[GoalAmount] 
	,[Credits] 
	,[PaidThroughDate] 
	,[PriorMonthCoverage] 
	,[BillingCode] 
	,[CoverageCOBRAFlag] 
	,[ProductStartDate] 
	,[CarrierStartDate] 
	,[CarrierTerminationDate] 
	,[ProdOptCovTerminationDate] 
	,[PCP1Name] 
	,[PCP2Name] 
	,[EstablishedPCP1Patient] 
	,[EstablishedPCP2Patient] 
	,[TerminationDate] 
	,[ChoiceAmt1] 
	,[ChoiceAmt2] 
	,[ChoiceText1] 
	,[ChoiceText2] 
	,[ChoiceText3] 
	,[ChoiceText4] 
	,[ChoiceText5] 
	,[ChoiceText6] 
	,[ChoiceText7] 
	,[ChoiceText8]
	,[SavedDateTime])
SELECT

   @intJobID as mapJobID
   ,@intJobRunLogID as mapJobRunLogID
   ,mapDirectionFlag
   ,mapSystemID
   ,@intClientID as mapClientID
   ,mapRecordType
   ,mapActionCode
   ,mapErrorCode
	
	,[ClientGroupID] 
	,[ClientKey] 
	,[SubscriberID] 
	,[MemberID] 
	,[EnrollID] 
	,[NextYearCoverageFlag] 
	,[PendingCoverageFlag] 
	,[EnrollmentStatusCode] 
	,[BenefitID] 
	,[PlanID] 
	,[TierID] 
	,[SignatureDate] 
	,[CoverageBeginDate] 
	,[CoverageChangeDate] 
	,[CoverageCostChangeDate] 
	,[CoverageEndDate] 
	,[AssignmentDate] 
	,[TerminationAssignmentDate] 
	,[EventDate] 
	,[EventName] 
	,[ElectionTypeCode] 
	,[TaxFlag] 
	,[PayPeriodCost1] 
	,[PayPeriodCost2] 
	,[SubscriberCost] 
	,[EmployerCost] 
	,[MonthlyPremium] 
	,[CoverageAmount1] 
	,[CoverageAmount2] 
	,[VolumeAge] 
	,[GoalAmount] 
	,[Credits] 
	,[PaidThroughDate] 
	,[PriorMonthCoverage] 
	,[BillingCode] 
	,[CoverageCOBRAFlag] 
	,[ProductStartDate] 
	,[CarrierStartDate] 
	,[CarrierTerminationDate] 
	,[ProdOptCovTerminationDate] 
	,[PCP1Name] 
	,[PCP2Name] 
	,[EstablishedPCP1Patient] 
	,[EstablishedPCP2Patient] 
	,[TerminationDate] 
	,[ChoiceAmt1] 
	,[ChoiceAmt2] 
	,[ChoiceText1] 
	,[ChoiceText2] 
	,[ChoiceText3] 
	,[ChoiceText4] 
	,[ChoiceText5] 
	,[ChoiceText6] 
	,[ChoiceText7] 
	,[ChoiceText8] 
	,[SavedDateTime]
FROM dsDataIOMemberCoverage 
WHERE  mapDataSetID = @intDataSetID
AND mapErrorCode IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15
		GOTO ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  



RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOClientDivision to DataIOClientDivision'
			WHEN 2 THEN 'Error copying dsDataIOClientLocation to DataIOClientLocation'
			WHEN 3 THEN 'Error copying dsDataIOClientDepartment to DataIOClientDepartment'
			WHEN 4 THEN 'Error copying dsDataIOClientBenefitClass to DataIOClientBenefitClass'
			WHEN 5 THEN 'Error copying dsDataIOClientBenefitPlan to DataIOClientBenefitPlan'
			WHEN 6 THEN 'Error copying dsDataIOClientBusinessUnit to DataIOClientBusinessUnit'
			WHEN 7 THEN 'Error copying dsDataIOMemberAdditionalInfo to DataIOMemberAdditionalInfo'
			WHEN 8 THEN 'Error copying dsDataIOSalary to DataIOSalary'
			WHEN 9 THEN 'Error copying dsDataIOMemberCustomHR to DataIOMemberCustomHR'
			WHEN 10 THEN 'Error copying dsDataIOMemberCustomBenefit to DataIOMemberCustomBenefit'
			WHEN 11 THEN 'Error copying dsDataIOMemberCustomEmployment to DataIOMemberCustomEmployment'
			WHEN 12 THEN 'Error copying dsDataIOMemberCustomDemographic to DataIOMemberCustomDemographic'
			WHEN 13 THEN 'Error copying dsDataIOMemberBusinessUnit to DataIOMemberBusinessUnit'
			WHEN 14 THEN 'Error copying dsDataIOMemberRegion to DataIOMemberRegion'
			WHEN 15 THEN 'Error copying dsDataIOMemberCoverage to DataIOMemberCoverage'
		
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO