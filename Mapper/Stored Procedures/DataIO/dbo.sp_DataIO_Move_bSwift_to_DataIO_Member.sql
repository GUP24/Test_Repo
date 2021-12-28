create procedure stage.sp_DataIO_Move_bSwift_to_DataIO_Member
(
	@intClientID  int,
	@intJobID    int,
	@intSystemID  int,
	@intJobRunLogID  int,
	@intDirectionFlag int
)

AS

/******************************************************************
Purpose : This Proc will populate the member demographic DataIO table(s).
   Table(s): DataIOMember, DataIOMemberAdditionalInfo, DataIOSalary

Inputs  :   mapClientID
   mapJobID
   mapSystemID
   mapJobRunLogID
   mapDirectionFlag

Returns :   None

Authors : Bobby Viall  08/03/2010

History :   Bobby Viall  12/09/2010
    Added Emp.[employmentStatusLV] --> [EmploymentStatusCode] to the DataIOMember insert statement.
   Gaye Finn  03/15/2011
    Added Loc.LocationId Field  QC#117347
   Gaye Finn  03/15/2011
    Added BSwiftMemberCustomHR,BSwiftMemberCustomEmployment,BSwiftMemberCustomBenefit,BSwiftMemberCustomDemographic Tables  QC#118062
   Gaye Finn  03/25/2011
    Changed DATAIOMember.DepartmentCode to pull from BSwiftClientDepartment.DepartmentCode (QC# 119943)
   Bobby Viall  04/06/2011
    verified all mapping is correct per new spec from business
   Bobby Viall  04/28/2011
    Added DataIOMemberBusinessUnit, DataIOMemberRegion
   Gaye Finn 09/21/2011
    Modified to only include latest bSwiftMemberCompensation record per user to prevent duplicates (QC# 138093)
   Bobby Viall   01/18/2012
    verified all mapping is correct per the latest spec (updated 12/13/2011) as of 1/18/2012
   Gaye Finn 08/24/2012
    Update to Retirement Date field as per new Mapping requirements
   Jeremy Gannaway		09/16/2013		QC# 182810
    Added mapClientID to several joins
   Richard Collins      05/02/2014      QC# 191642
    Added 2 columns in DataIOMember Move for DependentStatusCode, DependentStatusDescription

Notes :

*******************************************************************/

DECLARE @intError   int
DECLARE @varMessage   varchar(2000)
DECLARE @varSPName   varchar(100)
DECLARE @varLogMsg   varchar(255)

SET  @varSPName = 'sp_DataIO_Move_bSwift_to_DataIO_Member'


SET  @varLogMsg = 'Move XML data into the DataIOMember table'

INSERT INTO DataIOMember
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
  ,[LocationCode2]
  ,[LocationEffectiveDate]
  ,[DepartmentCode]
  ,[DepartmentEffectiveDate]
  ,[DivisionCode]
  ,[DivisionEffectiveDate]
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
  ,[Email]
  -- QC #191642
  ,[DependentStatusCode]
  ,[DependentStatusDescription]
  -- End QC #191642
  )

SELECT  @intJobID        -- [mapJobID]
  ,@intJobRunLogID      -- [mapJobRunLogID]
  ,@intDirectionFlag      -- [mapDirectionFlag]
  ,@intSystemID       -- [mapSystemID]
  ,@intClientID       -- [mapClientID]
  ,'ME'         -- [mapRecordType]
  ,NULL         -- [mapActionCode]
  ,NULL         -- [mapErrorCode]
  ,Mem.[ClientID]       -- [ClientGroupID]
  ,Emp.[EmployeeID]      -- [ClientKey]
  ,Mem.[PrimaryUserID]     -- [SubscriberID]
  ,Mem.[UserID]       -- [MemberID]
  ,NULL         -- [MemberGUID]
  ,0          -- [TestFlag]

  ,Mem.[relationshipLV]     -- [RelationCode]
  ,Mem.[ssn]        -- [SSN]
  ,NULL         -- [DependentOrder]
  ,NULL         -- [BeneficiaryCode]
  ,NULL         -- [VerificationFlag]
  ,NULL         -- [VerificationEffectiveDate]
  ,Emp.[employmentStatusLV]    -- [EmploymentStatusCode]
  ,LEFT(Emp.[employmentStatusDate],19) -- [EmploymentStatusEffectiveDate]
  ,NULL         -- [MemberStatusCode]
  ,NULL         -- [MemberStatusEffectiveDate]
  ,Ben.[benefitclassID]     -- [ClassCode]
  ,Ben.[EffectiveDate]     -- [ClassEffectiveDate]
  ,CLLoc.[LocationCode]     -- [LocationCode]
  ,Loc.[LocationID]      -- [LocationCode2]
  ,Loc.[EffectiveDate]     -- [LocationEffectiveDate]
  ,CLDpt.[DepartmentCode]     -- [DepartmentCode]
  ,Dpt.[EffectiveDate]     -- [DepartmentEffectiveDate]
  ,CLDiv.[DivisionCode]     -- [DivisionCode]
  ,Div.[EffectiveDate]     -- [DivisionEffectiveDate]
  ,Emp.[jobName]       -- [JobTitleCode]   -- updated per latest spec as of 1/18/2012
  ,NULL         -- [JobTitleEffectiveDate]
  ,NULL         -- [OccupationCode]
  ,Cmp.[hoursPerWeek]      -- [HoursWorkedPerWeek]
  ,Emp.[payscheduleTypeLV]    -- [PayCycleCode]
  ,Emp.[timeStatusLV]      -- [PayStatusCode]
  ,NULL         -- [PayCheckFreq]
  ,Mem.[birthDate]      -- [BirthDate]
  ,NULL         -- [BirthState]
  ,Emp.[hireDate]       -- [HireDate]
  ,Emp.[RehireDate]      -- [RehireDate]
  ,NULL         -- [AdjustedHireDate]
  ,CASE         -- [TerminationDate]
    WHEN CAST(Emp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Emp.[terminationDate]
   END
  ,CASE         -- [RetirementDate]
    WHEN Emp.[employmentStatusLV]=0 AND Emp.[TermReasonLV] = '2' THEN Emp.[terminationDate]
    WHEN Emp.[employmentStatusLV]=3 THEN LEFT(Emp.[employmentStatusDate],19)
    ELSE NULL
   END
  ,LEFT(Emp.[loaStartDate],19)   -- [LOABeginDate]
  ,LEFT(Emp.[loaEndDate],19)    -- [LOAEndDate]
  ,Emp.[loaStatus]      -- [LOAStatusCode]
  ,Emp.[loaPayStatus]      -- [LOAPayStatusCode]
  ,NULL         -- [LTDBeginDate]
  ,NULL         -- [LTDEndDate]
  ,CASE         -- [DeathDate]
    WHEN Emp.[TermReasonLV] = '4' THEN Emp.[terminationDate]
    ELSE NULL
   END
  ,Mem.[disabledYN]      -- [DisabledFlag]
  ,Mem.[LoginName]      -- [LoginUserName]
  ,NULL         -- [LoginPassword]
  ,Mem.[gender]       -- [GenderCode]
  ,Mem.[maritalLV]      -- [MaritalStatusCode]
  ,NULL         -- [NamePrefix]
  ,Mem.[firstName]      -- [NameFirst]
  ,Mem.[middleInitial]     -- [NameMiddle]
  ,Mem.[lastName]       -- [NameLast]
  ,NULL         -- [NameSuffix]
  ,Mem.[addressLine1]      -- [Address1]
  ,Mem.[addressLine2]      -- [Address2]
  ,Mem.[city]        -- [City]
  ,Mem.[stateCode]      -- [State]
  ,Mem.[zip]        -- [Zip]
  ,NULL         -- [County]
  ,Mem.[countrycode]      -- [Country]
  ,LEFT(Mem.[addressSavedDate],19)  -- [AddressEffectiveDate]
  ,NULL         -- [OverrideEligibilityFlag]
  ,NULL         -- [OverrideZip]
  ,NULL         -- [OverrideState]
  ,Mem.[homephone]      -- [HomePhone]
  ,NULL         -- [CellPhone]
  ,Emp.[workPhone]      -- [WorkPhone]
  ,NULL         -- [WorkPhoneExt]
  ,NULL         -- [Fax]
  ,Mem.[HomeEmail]      -- [Email]
  -- QC #191642
  ,Mem.[UserStatusLV]   -- Dependent Status code in bSwift
  ,Mem.[userStatusDescription]  -- Dependent Status Description
  -- End QC #191642
FROM bSwiftMember Mem
LEFT JOIN bSwiftEmployeeInfo Emp
 ON Mem.userID   = Emp.userID
 AND Mem.mapClientID = Emp.mapClientID
LEFT JOIN bSwiftMemberLocation Loc
 ON Mem.userID   = Loc.userID
 AND Mem.mapClientID = Loc.mapClientID
LEFT JOIN bSwiftClientLocation CLLoc
 ON Loc.LocationID  = CLLoc.LocationID
 AND Loc.mapClientID  = CLLoc.mapClientID
LEFT JOIN bSwiftMemberDiv Div
 ON Mem.userID   = Div.userID
 AND Mem.mapClientID = Div.mapClientID
LEFT JOIN bSwiftClientDivision CLDiv
 ON Div.DivisionID  = CLDiv.DivisionID
 AND Div.mapClientID  = CLDiv.mapClientID
LEFT JOIN bSwiftMemberDept Dpt
 ON Mem.userID = Dpt.userID
 AND Mem.mapClientID = Dpt.mapClientID
LEFT JOIN bSwiftClientDept CLDpt
 ON Dpt.DepartmentID = CLDpt.DepartmentID
 AND Dpt.mapClientID  = CLDpt.mapClientID
LEFT JOIN (
 SELECT
 MC.hoursPerWeek,
 [MC].UserId,
 RANK() OVER (PARTITION BY [MC].[UserId]  ORDER BY MC.EffectiveDate DESC) AS Priority
 FROM bSwiftMemberCompensation MC
 WHERE  MC.mapClientID  = @intClientID  AND CAST(IsNull(removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)  ) AS Cmp
 ON Mem.userID   = Cmp.userID AND CMP.Priority=1
 LEFT JOIN bSwiftMemBenClass Ben
  ON Mem.userID   = Ben.userID
  AND Mem.mapClientID = Ben.mapClientID
WHERE Mem.mapClientID  = @intClientID
 AND Mem.UserID   IS NOT NULL


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END



SET  @varLogMsg = 'Move XML data into the DataIOMemberAdditionalInfo table'

INSERT INTO DataIOMemberAdditionalInfo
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
SELECT @intJobID      -- [mapJobID]
  ,@intJobRunLogID    -- [mapJobRunLogID]
  ,@intDirectionFlag    -- [mapDirectionFlag]
  ,@intSystemID     -- [mapSystemID]
  ,@intClientID     -- [mapClientID]
  ,'MA'       -- [mapRecordType]
  ,NULL       -- [mapActionCode]
  ,NULL       -- [mapErrorCode]
  ,Mem.[ClientID]     -- [ClientGroupID]
  ,Emp.[EmployeeID]    -- [ClientKey]
  ,Mem.[PrimaryUserID]   -- [SubscriberID]
  ,Mem.[UserID]     -- [MemberID]

  ,Emp.[SeniorityDate]   -- [SeniorityDate]
  ,Emp.[TermReasonLV]    -- [TerminationReason]
  ,NULL       -- [TerminationCode]
  ,NULL       -- [LastDayWorked]
  ,CLMrg.[RegionCode]    -- [RegionCode]
  ,NULL --Mrg.[EffectiveDate] -- [RegionChangeDate]   -- updated per latest spec as of 1/18/2012
  ,NULL       -- [PersonalDays]
  ,NULL       -- [Holidays]
  ,NULL       -- [Vacation]
  ,NULL       -- [PaidTimeOff]
  ,NULL       -- [SickTime]
  ,CLMbu.[BusinessUnitCode]  -- [BusinessUnitCode]
  ,NULL --Mbu.[EffectiveDate]  -- [BusinessUnitChangeDate]  -- updated per latest spec as of 1/18/2012
  ,Mem.[fullTimeStudentYN]  -- [FullTimeStudentFlag]
  ,NULL       -- [FullTimeStudentVerificationDate]
  ,NULL       -- [EthnicCode]
  ,NULL       -- [CitizenshipStatus]
  ,NULL       -- [HealthRelatedCode]
  ,Mem.[smoker]     -- [TobaccoUserFlag]
  ,NULL       -- [Height]
  ,NULL       -- [Weight]
  ,NULL       -- [MailingAddress1]
  ,NULL       -- [MailingAddress2]
  ,NULL       -- [MailingCity]
  ,NULL       -- [MailingState]
  ,NULL       -- [MailingZip]
  ,NULL       -- [MailingCounty]
  ,NULL       -- [MailingCountry]
  ,NULL       -- [HomePhone2]
  ,NULL       -- [CellPhone2]
  ,NULL       -- [WorkPhone2]
  ,NULL       -- [WorkPhone2Ext]
  ,NULL       -- [Fax2]
  ,Emp.[WorkEmail] --NULL  -- [Email2]      -- updated per latest spec as of 1/18/2012
  ,NULL       -- [SchoolName]
  ,NULL       -- [SchoolAddress]
  ,NULL       -- [SchoolAddress1]
  ,NULL       -- [SchoolCity]
  ,NULL       -- [SchoolState]
  ,NULL       -- [SchoolZip]
  ,NULL       -- [SchoolPhone]
  ,NULL       -- [CustodialFlag]
  ,NULL       -- [ResponsiblePersonCode]
  ,NULL       -- [CustodialFirstName]
  ,NULL       -- [CustodialLastName]
  ,NULL       -- [CustodialAddress]
  ,NULL       -- [CustodialAddress1]
  ,NULL       -- [CustodialCity]
  ,NULL       -- [CustodialState]
  ,NULL       -- [CustodialZip]
  ,NULL       -- [CustodialPhone]
  ,NULL       -- [AutoEnrollFlag]
  ,NULL       -- [ImportTypeCode]
  ,NULL       -- [ImportOptionCode]
FROM bSwiftMember Mem
LEFT JOIN bSwiftEmployeeInfo Emp
 ON Mem.userID  = Emp.userID
 AND Mem.mapClientID = Emp.mapClientID
LEFT JOIN bSwiftMemberBusinessUnit Mbu
 ON Mem.userID  = Mbu.userID
 AND Mem.mapClientID = Mbu.mapClientID
LEFT JOIN bSwiftClientBusinessUnit CLMbu
 ON Mbu.BusinessUnitID = CLMbu.BusinessUnitID
 AND Mbu.mapClientID  = CLMbu.mapClientID
LEFT JOIN bSwiftMemberRegion Mrg
 ON Mem.userID  = Mrg.userID
 AND Mem.mapClientID = Mrg.mapClientID
LEFT JOIN bSwiftClientRegion CLMrg
 ON Mrg.RegionID  = CLMrg.RegionID
 AND Mrg.mapClientID  = CLMrg.mapClientID
WHERE Mem.mapClientID = @intClientID
 AND Mem.UserID  IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 2
  GOTO ERRORHANDLER
 END



-- *** Annual Salary *** --
SET  @varLogMsg = 'Move XML data into the DataIOSalary table for Annual Salary '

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
SELECT @intJobID    -- [mapJobID]
  ,@intJobRunLogID  -- [mapJobRunLogID]
  ,@intDirectionFlag  -- [mapDirectionFlag]
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID   -- [mapClientID]
  ,'SA'     -- [mapRecordType]
  ,NULL     -- [mapActionCode]
  ,NULL     -- [mapErrorCode]
  ,Mem.[ClientID]   -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,Mem.[PrimaryUserID] -- [SubscriberID]
  ,Mem.[UserID]   -- [MemberID]

  ,0      -- [NextYearRecordFlag]
  ,'annualSalary'   -- [SalaryName]
  ,Cmp.[annualSalary]  -- [SalaryValue]
  ,Cmp.[EffectiveDate] -- [SalaryBeginDate]
  ,CASE     -- [SalaryEndDate]
    WHEN CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cmp.[terminationDate]
   END
  ,NULL     -- [SalaryPaidDate]
FROM bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
 ON Mem.userID   = Cmp.userID
 AND Mem.mapClientID = Cmp.mapClientID
 AND CAST(IsNull(Cmp.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE Mem.mapClientID  = @intClientID
 AND Mem.UserID   IS NOT NULL
 AND Cmp.annualSalary IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 3
  GOTO ERRORHANDLER
 END



-- *** Benefit Base Salary *** --
SET  @varLogMsg = 'Move XML data into the DataIOSalary table for Benefit Base Salary '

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
SELECT @intJobID     -- [mapJobID]
  ,@intJobRunLogID   -- [mapJobRunLogID]
  ,@intDirectionFlag   -- [mapDirectionFlag]
  ,@intSystemID    -- [mapSystemID]
  ,@intClientID    -- [mapClientID]
  ,'SA'      -- [mapRecordType]
  ,NULL      -- [mapActionCode]
  ,NULL      -- [mapErrorCode]
  ,Mem.[ClientID]    -- [ClientGroupID]
  ,NULL      -- [ClientKey]
  ,Mem.[PrimaryUserID]  -- [SubscriberID]
  ,Mem.[UserID]    -- [MemberID]

  ,0       -- [NextYearRecordFlag]
  ,'benefitBaseSalary'  -- [SalaryName]
  ,Cmp.[benefitBaseSalary] -- [SalaryValue]
  ,Cmp.[EffectiveDate]  -- [SalaryBeginDate]
  ,CASE      -- [SalaryEndDate]
    WHEN CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cmp.[terminationDate]
   END
  ,NULL      -- [SalaryPaidDate]
FROM bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
 ON Mem.userID = Cmp.userID
 AND Mem.mapClientID = Cmp.mapClientID
 AND CAST(IsNull(Cmp.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE Mem.mapClientID   = @intClientID
 AND Mem.UserID    IS NOT NULL
 AND Cmp.benefitBaseSalary IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 4
  GOTO ERRORHANDLER
 END



-- *** Hourly Rate *** --
SET  @varLogMsg = 'Move XML data into the DataIOSalary table for Hourly Rate '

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
SELECT @intJobID    -- [mapJobID]
  ,@intJobRunLogID  -- [mapJobRunLogID]
  ,@intDirectionFlag  -- [mapDirectionFlag]
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID   -- [mapClientID]
  ,'SA'     -- [mapRecordType]
  ,NULL     -- [mapActionCode]
  ,NULL     -- [mapErrorCode]
  ,Mem.[ClientID]   -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,Mem.[PrimaryUserID] -- [SubscriberID]
  ,Mem.[UserID]   -- [MemberID]

  ,0      -- [NextYearRecordFlag]
  ,'hourlyRate'   -- [SalaryName]
  ,Cmp.[hourlyRate]  -- [SalaryValue]
  ,Cmp.[EffectiveDate] -- [SalaryBeginDate]
  ,CASE     -- [SalaryEndDate]
    WHEN CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cmp.[terminationDate]
   END
  ,NULL     -- [SalaryPaidDate]
FROM bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
 ON Mem.userID   = Cmp.userID
 AND Mem.mapClientID = Cmp.mapClientID
 AND CAST(IsNull(Cmp.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE Mem.mapClientID  = @intClientID
 AND Mem.UserID   IS NOT NULL
 AND Cmp.hourlyRate  IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 5
  GOTO ERRORHANDLER
 END



-- *** Hourly Rate 2 *** --
SET  @varLogMsg = 'Move XML data into the DataIOSalary table for Hourly Rate 2 '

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
SELECT @intJobID    -- [mapJobID]
  ,@intJobRunLogID  -- [mapJobRunLogID]
  ,@intDirectionFlag  -- [mapDirectionFlag]
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID   -- [mapClientID]
  ,'SA'     -- [mapRecordType]
  ,NULL     -- [mapActionCode]
  ,NULL     -- [mapErrorCode]
  ,Mem.[ClientID]   -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,Mem.[PrimaryUserID] -- [SubscriberID]
  ,Mem.[UserID]   -- [MemberID]

  ,0      -- [NextYearRecordFlag]
  ,'hourlyRate2'   -- [SalaryName]
  ,Cmp.[hourlyRate2]  -- [SalaryValue]
  ,Cmp.[EffectiveDate] -- [SalaryBeginDate]
  ,CASE     -- [SalaryEndDate]
    WHEN CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cmp.[terminationDate]
   END
  ,NULL     -- [SalaryPaidDate]
FROM bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
 ON Mem.userID   = Cmp.userID
 AND Mem.mapClientID = Cmp.mapClientID
 AND CAST(IsNull(Cmp.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE Mem.mapClientID  = @intClientID
 AND Mem.UserID   IS NOT NULL
 AND Cmp.hourlyRate2  IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 6
  GOTO ERRORHANDLER
 END



-- *** Hourly Rate 3 *** --
SET  @varLogMsg = 'Move XML data into the DataIOSalary table for Hourly Rate 3 '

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
SELECT @intJobID    -- [mapJobID]
  ,@intJobRunLogID  -- [mapJobRunLogID]
  ,@intDirectionFlag  -- [mapDirectionFlag]
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID   -- [mapClientID]
  ,'SA'     -- [mapRecordType]
  ,NULL     -- [mapActionCode]
  ,NULL     -- [mapErrorCode]
  ,Mem.[ClientID]   -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,Mem.[PrimaryUserID] -- [SubscriberID]
  ,Mem.[UserID]   -- [MemberID]

  ,0      -- [NextYearRecordFlag]
  ,'hourlyRate3'   -- [SalaryName]
  ,Cmp.[hourlyRate3]  -- [SalaryValue]
  ,Cmp.[EffectiveDate] -- [SalaryBeginDate]
  ,CASE     -- [SalaryEndDate]
    WHEN CAST(Cmp.[terminationDate] AS DateTime) >= CAST('12/31/9999' AS DateTime) THEN NULL
    ELSE Cmp.[terminationDate]
   END
  ,NULL     -- [SalaryPaidDate]
FROM bSwiftMember Mem
INNER JOIN bSwiftMemberCompensation Cmp
 ON Mem.userID   = Cmp.userID
 AND Mem.mapClientID = Cmp.mapClientID
 AND CAST(IsNull(Cmp.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)
WHERE Mem.mapClientID  = @intClientID
 AND Mem.UserID   IS NOT NULL
 AND Cmp.hourlyRate3  IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 7
  GOTO ERRORHANDLER
 END









-- *** DataIOMemberCustomHR *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberCustomHR table'

INSERT INTO DataIOMemberCustomHR
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapRecordType]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[MemberID]
  ,[fieldID]
  ,[fieldName]
  ,[Answer]
  ,[DropDownNumericValue]
  ,[savedDateTime])
SELECT  @intJobID      -- [mapJobID]
  ,@intJobRunLogID    -- [mapJobRunLogID]
  ,@intDirectionFlag    -- [mapDirectionFlag]
  ,@intSystemID     -- [mapSystemID]
  ,@intClientID     -- [mapClientID]
  ,'MCH'       -- [mapRecordType]
  ,NULL       -- [mapActionCode]
  ,NULL       -- [mapErrorCode]
 ,MEMHR.[userID]     -- [MemberID]
  ,MEMHR.[fieldID]    -- [fieldID]
  ,MEMHR.[fieldName]    -- [fieldName]
  ,MEMHR.[Answer]     -- [Answer]
  ,MEMHR.[DropDownNumericValue] -- [DropDownNumericValue]
  ,MEMHR.[savedDateTime]   -- [savedDateTime]

FROM [bSwiftMemberCustomHRFields] MEMHR
WHERE MEMHR.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 8
  GOTO ERRORHANDLER
 END





-- *** DataIOMemberCustomBenefit *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberCustomBenefit table'

INSERT INTO DataIOMemberCustomBenefit
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapRecordType]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[MemberID]
  ,[fieldID]
  ,[fieldName]
  ,[Answer]
  ,[DropDownNumericValue]
  ,[savedDateTime])
SELECT  @intJobID       -- [mapJobID]
  ,@intJobRunLogID     -- [mapJobRunLogID]
  ,@intDirectionFlag     -- [mapDirectionFlag]
  ,@intSystemID      -- [mapSystemID]
  ,@intClientID      -- [mapClientID]
  ,'MCB'        -- [mapRecordType]
  ,NULL        -- [mapActionCode]
  ,NULL        -- [mapErrorCode]
  ,MEMBEN.[userID]     -- [MemberID]
  ,MEMBEN.[fieldID]     -- [fieldID]
  ,MEMBEN.[fieldName]     -- [fieldName]
  ,MEMBEN.[Answer]     -- [Answer]
  ,MEMBEN.[DropDownNumericValue]  -- [DropDownNumericValue]
  ,MEMBEN.[savedDateTime]    -- [savedDateTime]

FROM [bSwiftMemberCustomBenefitFields] MEMBEN
WHERE MEMBEN.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 9
  GOTO ERRORHANDLER
 END



-- *** DataIOMemberCustomEmployment *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberCustomEmployment table'

INSERT INTO DataIOMemberCustomEmployment
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapRecordType]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[MemberID]
  ,[fieldID]
  ,[fieldName]
  ,[Answer]
  ,[DropDownNumericValue]
  ,[savedDateTime])
SELECT  @intJobID      -- [mapJobID]
  ,@intJobRunLogID    -- [mapJobRunLogID]
  ,@intDirectionFlag    -- [mapDirectionFlag]
  ,@intSystemID     -- [mapSystemID]
  ,@intClientID     -- [mapClientID]
  ,'MCE'       -- [mapRecordType]
  ,NULL       -- [mapActionCode]
  ,NULL       -- [mapErrorCode]
        ,MEMEMP.[userID]    -- [MemberID]
        ,MEMEMP.[fieldID]    -- [fieldID]
        ,MEMEMP.[fieldName]    -- [fieldName]
        ,MEMEMP.[Answer]    -- [Answer]
        ,MEMEMP.[DropDownNumericValue] -- [DropDownNumericValue]
        ,MEMEMP.[savedDateTime]   -- [savedDateTime]

FROM [bSwiftMemberCustomEmploymentFields] MEMEMP
WHERE MEMEMP.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 10
  GOTO ERRORHANDLER
 END




-- *** DataIOMemberCustomDemographic *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberCustomDemographic table'

INSERT INTO DataIOMemberCustomDemographic
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapRecordType]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[MemberID]
  ,[fieldID]
  ,[fieldName]
  ,[Answer]
  ,[DropDownNumericValue]
  ,[savedDateTime])
SELECT  @intJobID      -- [mapJobID]
  ,@intJobRunLogID    -- [mapJobRunLogID]
  ,@intDirectionFlag    -- [mapDirectionFlag]
  ,@intSystemID     -- [mapSystemID]
  ,@intClientID     -- [mapClientID]
  ,'MCD'       -- [mapRecordType]
  ,NULL       -- [mapActionCode]
  ,NULL       -- [mapErrorCode]
  ,MEMDEMO.[userID]    -- [MemberID]
  ,MEMDEMO.[fieldID]    -- [fieldID]
  ,MEMDEMO.[fieldName]   -- [fieldName]
  ,MEMDEMO.[Answer]    -- [Answer]
  ,MEMDEMO.[DropDownNumericValue] -- [DropDownNumericValue]
  ,MEMDEMO.[savedDateTime]  -- [savedDateTime]
FROM [bSwiftMemberCustomDemographicFields] MEMDEMO
WHERE MEMDEMO.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 11
  GOTO ERRORHANDLER
 END




-- *** DataIOMemberBusinessUnit *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberBusinessUnit table'

INSERT INTO DataIOMemberBusinessUnit
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[ClientGroupID]
  ,[ClientKey]
  ,[MemberID]
  ,[MemberBusinessUnitID]
  ,[BusinessUnitID]
  ,[EffectiveDate]
  ,[TerminationDate])
SELECT  @intJobID     -- [mapJobID]
  ,@intJobRunLogID   -- [mapJobRunLogID]
  ,@intDirectionFlag   -- [mapDirectionFlag]
  ,@intSystemID    -- [mapSystemID]
  ,@intClientID    -- [mapClientID]
  ,NULL      -- [mapActionCode]
  ,NULL      -- [mapErrorCode]
  ,Mem.[ClientID]    -- [ClientGroupID]
  ,NULL      -- [ClientKey]
  ,Mem.[UserID]    -- [MemberID]
  ,Mem.[UserBusinessUnitID] -- [MemberBusinessUnitID]
  ,Mem.[BusinessUnitID]  -- [BusinessUnitID]
  ,Mem.[EffectiveDate]  -- [EffectiveDate]
  ,Mem.[TerminationDate]  -- [TerminationDate]
FROM [bSwiftMemberBusinessUnit] Mem
WHERE   Mem.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 12
  GOTO ERRORHANDLER
 END




-- *** DataIOMemberRegion *** --
SET  @varLogMsg = 'Move XML data into the DataIOMemberRegion table'

INSERT INTO DataIOMemberRegion
  ([mapJobID]
  ,[mapJobRunLogID]
  ,[mapDirectionFlag]
  ,[mapSystemID]
  ,[mapClientID]
  ,[mapActionCode]
  ,[mapErrorCode]
  ,[ClientGroupID]
  ,[ClientKey]
  ,[MemberID]
  ,[MemberRegionID]
  ,[RegionID]
  ,[EffectiveDate]
  ,[TerminationDate])
SELECT  @intJobID    -- [mapJobID]
  ,@intJobRunLogID  -- [mapJobRunLogID]
  ,@intDirectionFlag  -- [mapDirectionFlag]
  ,@intSystemID   -- [mapSystemID]
  ,@intClientID   -- [mapClientID]
  ,NULL     -- [mapActionCode]
  ,NULL     -- [mapErrorCode]
  ,Mem.[ClientID]   -- [ClientGroupID]
  ,NULL     -- [ClientKey]
  ,Mem.[UserID]   -- [MemberID]
  ,Mem.[UserRegionID]  -- [MemberRegionID]
  ,Mem.[RegionID]   -- [RegionID]
  ,Mem.[EffectiveDate] -- [EffectiveDate]
  ,Mem.[TerminationDate] -- [TerminationDate]
FROM [bSwiftMemberRegion] Mem
WHERE Mem.mapClientID  = @intClientID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
 BEGIN
  SET @intError = 13
  GOTO ERRORHANDLER
 END



RETURN


ERRORHANDLER:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
   WHEN 8 THEN 'Error - There was a problem inserting DataIOMemberCustomHR records. '
   WHEN 9 THEN 'Error - There was a problem inserting DataIOMemberCustomBenefit records. '
   WHEN 10 THEN 'Error - There was a problem inserting DataIOMemberCustomEmployment records. '
   WHEN 11 THEN 'Error - There was a problem inserting DataIOMemberCustomDemographic records. '
   WHEN 12 THEN 'Error - There was a problem inserting DataIOMemberBusinessUnit records. '
   WHEN 13 THEN 'Error - There was a problem inserting DataIOMemberRegion records. '
  END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
