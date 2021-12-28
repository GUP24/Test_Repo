SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C01_UHC    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_CUTX_C01_UHC]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_CUTX_C01_UHC]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_CUTX_C01_UHC] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

/******************************************************************
Purpose :   This will pull data for CUTX C01 UHC

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Modified	12/03/2002
									Added changes per version 1.1
			Hung Bui	Modified	01/27/2003									
									Added changes per version 1.2
									Modified 5.1.1 for PseudoSSN..  
									Added PseudoSSN statement to Employer ID Field. Position 28, Length 15
			Thuy Bui	Modified	01/09/2004
									Version 2004.03
									Use the greater of CoverageBeginDate or ProductPlanStartDate
			Thuy Bui	Modified	05/06/2004
									Version 2004.03
									We need to store eeDependentstatusID now for mapping RelationshipCode	

			R. Collins	Modified	08/25/2004	
									Version 2004.04
									Added 2 leading zeros to Positions 28.43
									Changed Country Code to US from USA
									Sending Marital Status if available.			
									
									Version 2004.05
									Updated from ISD sections 6,7,8,9

			R. Collins	Modified	9/15/2004	
									Bug Fix for PseudoSSN on EmployerID per TD #1494
*******************************************************************/

DECLARE @dteRefDate			datetime
DECLARE @dteBaseDate		datetime
DECLARE @dteLastFriday		datetime
DECLARE @intDayOfWeek		int
DECLARE @varReturn			varchar(255)

DECLARE @varAnnualEnrollment	varchar(255)
DECLARE @intAnnualEnrollment	int
DECLARE @dteProductPlanStartDate	datetime

/*
	DECLARE @intEmployersID	int
	DECLARE	@intJobsID 		int
	
	SET @intEmployersID 	= 17
	SET @intJobsID 			= 130
*/

--Purge the data for the load
DELETE 	DataOutCUTXUHCC01Header
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutCUTXUHCC01Detail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

SET @dteBaseDate = '1/1/2001'

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AnnualEnrollment', 	@varAnnualEnrollment OUTPUT

IF @varAnnualEnrollment IS NULL OR @varAnnualEnrollment = '0'
	SET @intAnnualEnrollment = 0
ELSE
	SET @intAnnualEnrollment = 1


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT INTO DataOutCUTXUHCC01Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		--[DependentsMapperID],
		[MapperID],
		[DatePolicyNumber],
		[DatePlanVariation],
		[DateReportingCode],
		[DatePlanCode],
		[DateMembersCoveredCode],
		[DateCancelReason],
		[VersionIndicator],
		[SubmissionGroupID],
		[RelationshipCode],
		[EmployeeID],
		[MemberSocialSecurityNumber],
		--[FormerEEID],
		--[PersonnelID],
		[EmploymentDate],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleName],
		[MemberBirthDate],
		[MemberGender],
		[MemberMaritalStatus],
		--[COBFlag],
		--[COBDate],
		--[Language],
		[PermanentStreetAddress],
		[PermanentStreetAddress2],
		[PermanentCity],
		[PermanentState],
		[PermanentZipcode],
		[PermanentCountryCode],
		--[MailingStreetAddress1],
		--[MailingStreetAddress2],
		--[MailingCity],
		--[MailingState],
		--[MailingZipcode],
		--[MailingCountryCode],
		[HomePhoneNumber],
		[DeathDate],
		--[XREFPayeeIndicator],
		--[XREFPayeeLastName],
		--[XREFPayeeFirstName],
		--[XREFPayeeSSN],
		--[DepartmentNbr],
		--[SubDepartmentNbr],
		[MemberIndicator],
		[PrimaryPhysicianMPINLocation],
		--[PrimaryPhysicianStartDate],
		--[PrimaryPhysicianStopDate],
		--[PrimaryPhysicianIPA],
		--[PrimaryPhysicianCurrentPatientIndicator],
		--[MedicareType],
		[MedicareAStartDate],
		[MedicareAStopDate],
		--[MedicareBStartDate],
		--[MedicareBStopDate],
		--[SalaryYear],
		--[Salary],
		--[SalaryInAreaOOP],
		--[SalaryOutAreaOOP],
		--[SalaryInAreaDed],
		--[SalaryOutAreaDed],
		--[ComUtil1],
		--[ComUtil2],
		--[MemberUtility1],
		--[SpecialUtility1],
		[CoverageType],
		[CoverageStartDate],
		[CoverageEndDate],
		--[CoveragePaidThruDate],
		[StructureField1],
		[StructureField2],
		[StructureField3],
		[StructureField4],
		[StructureField5],
		--[StructureField6],
		--[StructureField7],
		--[StructureField8],
		--[StructureField9],
		--[StructureField10],
		[MembersCovered],
		--[COBRAIndicatorCancelReason],
		--[EligUtil1],
		--[EligUtil2],
		--[EligUtil3],
		--[EligLongUtil1],
		--[LifeFlatAmount],
		--[LifeBenefitFactor],
		--[RiderDepFlag],
		--[RiderCriticalIllness],
		[CoverageType2],
		[CoverageStartDate2],
		[CoverageEndDate2],
		--[CoveragePaidThruDate2],
		[StructureField12],
		[StructureField22],
		[StructureField32],
		[StructureField42],
		--[StructureField52],
		--[StructureField62],
		--[StructureField72],
		--[StructureField82],
		--[StructureField92],
		--[StructureField102],
		[MembersCovered2],
		--[COBRAIndicatorCancelReason2],
		--[EligUtil12],
		--[EligUtil22],
		--[EligUtil32],
		--[EligLongUtil12],
		--[LifeFlatAmount2],
		--[LifeBenefitFactor2],
		--[RiderDepFlag2],
		--[RiderCriticalIllness2],
		[EndOfRecordDelimiter],
		[eeDependentstatusID],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	DISTINCT 
				P.mapEmployersID,				--[mapEmployersID],
				P.mapJobsID,					--[mapJobsID],
				P.mapFileLoadLogID,				--[mapFileLoadLogID],
				--								--[RecordID],
				P.PersonsID,					--[PersonsID],
				P.MapperID,						--[PersonsMapperID],
				--								--[DependentsMapperID],
				P.MapperID,						--[MapperID],
				@dteBaseDate,					--[DatePolicyNumber],
				@dteBaseDate,					--[DatePlanVariation],
				@dteBaseDate,					--[DateReportingCode],
				PC.CoverageBeginDate,			--[DatePlanCode],
				PC.CoverageChangeDate,			--[DateMembersCoveredCode],
				PC.CoverageEndDate,				--[DateCancelReason],
				'V1.20',						--[VersionIndicator],
				'CUTUNETF',						--[SubmissionGroupID],
				'18',							--[RelationshipCode],
				CASE
					WHEN PC.[PseudoSSN] IS NULL THEN P.[SSN]
					ELSE
						CASE
							WHEN LEN(LTRIM(RTRIM(PC.[PseudoSSN]))) = 0 THEN P.[SSN]
							ELSE PC.[PseudoSSN]
						END
				END,							--[EmployeeID],
				CASE
					WHEN PC.[PseudoSSN] IS NULL THEN P.[SSN]
					ELSE
						CASE
							WHEN LEN(LTRIM(RTRIM(PC.[PseudoSSN]))) = 0 THEN P.[SSN]
							ELSE PC.[PseudoSSN]
						END
				END,							--[MemberSocialSecurityNumber],
				--								--[FormerEEID],
				--								--[PersonnelID],
				-- P.OrgDate1,						--[EmploymentDate],
				PODV.[OrgDate1],				--[EmploymentDate],
				P.LastName,						--[MemberLastName],
				P.FirstName,					--[MemberFirstName],
				P.MiddleName,					--[MemberMiddleName],
				P.DateOfBirth,					--[MemberBirthDate],
				P.eeGenderID,					--[MemberGender],
				P.eeMaritalStatusID,			--[MemberMaritalStatus],
				--'N',							--[COBFlag],
				--								--[COBDate],
				--'ENG',						--[Language],
				P.Address,						--[PermanentStreetAddress],
				P.Address2,						--[PermanentStreetAddress2],
				P.City,							--[PermanentCity],
				P.State,						--[PermanentState],
				P.Zip,							--[PermanentZipcode],
				P.Country,						--[PermanentCountryCode],
				--P.Address,					--[MailingStreetAddress1],
				--P.Address2,					--[MailingStreetAddress2],
				--P.City,						--[MailingCity],
				--P.State,						--[MailingState],
				--P.Zip,						--[MailingZipcode],
				--P.Country,					--[MailingCountryCode],
				P.HomePhone,					--[HomePhoneNumber],
				P.DeathDate,					--[DeathDate],
				--								--[XREFPayeeIndicator],
				--								--[XREFPayeeLastName],
				--								--[XREFPayeeFirstName],
				--								--[XREFPayeeSSN],
				--								--[DepartmentNbr],
				--								--[SubDepartmentNbr],
				' ',							--[MemberIndicator],
				PC.PCPName1,					--[PrimaryPhysicianMPINLocation],
				--								--[PrimaryPhysicianStartDate],
				--								--[PrimaryPhysicianStopDate],
				--PC.PCPName1,					--[PrimaryPhysicianIPA],
				--'72',							--[PrimaryPhysicianCurrentPatientIndicator],
				--								--[MedicareType],
				P.MedicareABeginDate,			--[MedicareAStartDate],
				P.MedicareAEndDate,				--[MedicareAStopDate],
				--P.MedicareBBeginDate,			--[MedicareBStartDate],
				--P.MedicareBEndDate,			--[MedicareBStopDate],
				--								--[SalaryYear],
				--								--[Salary],
				--								--[SalaryInAreaOOP],
				--								--[SalaryOutAreaOOP],
				--								--[SalaryInAreaDed],
				--								--[SalaryOutAreaDed],
				--								--[ComUtil1],
				--								--[ComUtil2],
				--								--[MemberUtility1],
				--								--[SpecialUtility1],
				'HMO',							--[CoverageType],
				[dbo].[mapMaxDate](
									CAST(PC.[CoverageBeginDate] AS datetime), 
									CAST(PROD.[ProductPlanStartDate] AS datetime)
									),	--[CoverageStartDate],
				PC.CoverageEndDate,				--[CoverageEndDate],
				--								--[CoveragePaidThruDate],
				'0702960',						--[StructureField1],
				'0702960',						--[StructureField2],
				'0001',							--[StructureField3],
				'0001',							--[StructureField4],
				'VE',							--[StructureField5],
				--								--[StructureField6],
				--								--[StructureField7],
				--								--[StructureField8],
				--								--[StructureField9],
				--								--[StructureField10],
				PC.eeCoverageLevelsID,			--[MembersCovered],
				--'TY',							--[COBRAIndicatorCancelReason],
				--								--[EligUtil1],
				--								--[EligUtil2],
				--								--[EligUtil3],
				--								--[EligLongUtil1],
				--								--[LifeFlatAmount],
				--								--[LifeBenefitFactor],
				--								--[RiderDepFlag],
				--								--[RiderCriticalIllness],
				'RX2',							--[CoverageType2],
				-- PC.CoverageBeginDate,			--[CoverageStartDate2],
				[dbo].[mapMaxDate](
									CAST(PC.[CoverageBeginDate] AS datetime), 
									CAST(PROD.[ProductPlanStartDate] AS datetime)
									),	--[CoverageStartDate2],
				PC.CoverageEndDate,				--[CoverageEndDate2],
				--								--[CoveragePaidThruDate2],
				'0702960',						--[StructureField12],
				'0702960',						--[StructureField22],
				'0001',							--[StructureField32],
				'0001',							--[StructureField42],
				--'VE',							--[StructureField52],
				--								--[StructureField62],
				--								--[StructureField72],
				--								--[StructureField82],
				--								--[StructureField92],
				--								--[StructureField102],
				PC.eeCoverageLevelsID,			--[MembersCovered2],
				--'TY',							--[COBRAIndicatorCancelReason2],
				--								--[EligUtil12],
				--								--[EligUtil22],
				--								--[EligUtil32],
				--								--[EligLongUtil12],
				--								--[LifeFlatAmount2],
				--								--[LifeBenefitFactor2],
				--								--[RiderDepFlag2],
				--								--[RiderCriticalIllness2],
				'|',							--[EndOfRecordDelimiter],
				NULL,							--[eeDependentstatusID],
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM 	Persons45 P 
				INNER JOIN PersonCoverage45 PC	
					ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 
					ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 
					ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
				INNER JOIN PersonOrgDateValue45 AS PODV
					ON PODV.[PersonsID] = P.[PersonsID]
		WHERE 	P.mapEmployersID = @intEmployersID
		AND 	P.mapJobsID = @intJobsID
		AND		PROD.EmployerKey = '1'
		AND		OPT.EmployerKey = '1'
		AND		(
				(PC.[CoverageEndDate] IS NULL) OR
				(PC.[CoverageEndDate] >= PROD.[ProductPlanStartDate])
				)
		)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC01UHCDetail
************************************************************/
INSERT INTO DataOutCUTXUHCC01Detail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DatePolicyNumber],
		[DatePlanVariation],
		[DateReportingCode],
		[DatePlanCode],
		[DateMembersCoveredCode],
		[DateCancelReason],
		[VersionIndicator],
		[SubmissionGroupID],
		[RelationshipCode],
		[EmployeeID],
		[MemberSocialSecurityNumber],
		--[FormerEEID],
		--[PersonnelID],
		--[EmploymentDate],
		[MemberLastName],
		[MemberFirstName],
		[MemberMiddleName],
		[MemberBirthDate],
		[MemberGender],
		[MemberMaritalStatus],
		--[COBFlag],
		--[COBDate],
		--[Language],
		[PermanentStreetAddress],
		[PermanentStreetAddress2],
		[PermanentCity],
		[PermanentState],
		[PermanentZipcode],
		[PermanentCountryCode],
		[MailingStreetAddress1],
		[MailingStreetAddress2],
		[MailingCity],
		[MailingState],
		[MailingZipcode],
		[MailingCountryCode],
		[HomePhoneNumber],
		--[DeathDate],
		--[XREFPayeeIndicator],
		--[XREFPayeeLastName],
		--[XREFPayeeFirstName],
		--[XREFPayeeSSN],
		--[DepartmentNbr],
		--[SubDepartmentNbr],
		[MemberIndicator],
		[PrimaryPhysicianMPINLocation],
		--[PrimaryPhysicianStartDate],
		--[PrimaryPhysicianStopDate],
		--[PrimaryPhysicianIPA],
		--[PrimaryPhysicianCurrentPatientIndicator],
		--[MedicareType],
		[MedicareAStartDate],
		[MedicareAStopDate],
		--[MedicareBStartDate],
		--[MedicareBStopDate],
		--[SalaryYear],
		--[Salary],
		--[SalaryInAreaOOP],
		--[SalaryOutAreaOOP],
		--[SalaryInAreaDed],
		--[SalaryOutAreaDed],
		--[ComUtil1],
		--[ComUtil2],
		--[MemberUtility1],
		--[SpecialUtility1],
		[CoverageType],
		[CoverageStartDate],
		[CoverageEndDate],
		--[CoveragePaidThruDate],
		[StructureField1],
		[StructureField2],
		[StructureField3],
		[StructureField4],
		[StructureField5],
		--[StructureField6],
		--[StructureField7],
		--[StructureField8],
		--[StructureField9],
		--[StructureField10],
		[MembersCovered],
		--[COBRAIndicatorCancelReason],
		--[EligUtil1],
		--[EligUtil2],
		--[EligUtil3],
		--[EligLongUtil1],
		--[LifeFlatAmount],
		--[LifeBenefitFactor],
		--[RiderDepFlag],
		--[RiderCriticalIllness],
		[CoverageType2],
		[CoverageStartDate2],
		[CoverageEndDate2],
		--[CoveragePaidThruDate2],
		[StructureField12],
		[StructureField22],
		[StructureField32],
		[StructureField42],
		--[StructureField52],
		--[StructureField62],
		--[StructureField72],
		--[StructureField82],
		--[StructureField92],
		--[StructureField102],
		[MembersCovered2],
		--[COBRAIndicatorCancelReason2],
		--[EligUtil12],
		--[EligUtil22],
		--[EligUtil32],
		--[EligLongUtil12],
		--[LifeFlatAmount2],
		--[LifeBenefitFactor2],
		--[RiderDepFlag2],
		--[RiderCriticalIllness2],
		[EndOfRecordDelimiter],
		[eeDependentstatusID],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	DISTINCT 
				P.mapEmployersID,				--[mapEmployersID],
				P.mapJobsID,					--[mapJobsID],
				P.mapFileLoadLogID,				--[mapFileLoadLogID],
				--								--[RecordID],
				P.PersonsID,					--[PersonsID],
				P.MapperID,						--[PersonsMapperID],
				D.MapperID,						--[DependentsMapperID],
				D.MapperID,						--[MapperID],
				@dteBaseDate,					--[DatePolicyNumber],
				@dteBaseDate,					--[DatePlanVariation],
				@dteBaseDate,					--[DateReportingCode],
				DC.CoverageBeginDate,			--[DatePlanCode],
				DC.CoverageChangeDate,			--[DateMembersCoveredCode],
				DC.CoverageEndDate,				--[DateCancelReason],
				'V1.20',						--[VersionIndicator],
				'CUTUNETF',						--[SubmissionGroupID],
				D.eeDependentRelationID,		--[RelationshipCode],
				CASE
					WHEN PC.[PseudoSSN] IS NULL THEN P.[SSN]
					ELSE
						CASE
							WHEN LEN(LTRIM(RTRIM(PC.[PseudoSSN]))) = 0 THEN P.[SSN]
							ELSE PC.[PseudoSSN]
						END
				END,							--[EmployeeID],						--[EmployeeID],
				CASE
					WHEN DC.[PseudoSSN] IS NULL THEN D.[SSN]
					ELSE
						CASE
							WHEN LEN(LTRIM(RTRIM(DC.[PseudoSSN]))) = 0 THEN D.[SSN]
							ELSE DC.[PseudoSSN]
						END
				END,							--[MemberSocialSecurityNumber],
				--								--[FormerEEID],
				--								--[PersonnelID],
				--								--[EmploymentDate],
				D.LastName,						--[MemberLastName],
				D.FirstName,					--[MemberFirstName],
				D.MiddleName,					--[MemberMiddleName],
				D.DateOfBirth,					--[MemberBirthDate],
				D.eeGenderID,					--[MemberGender],
				D.eeMaritalStatusID,			--[MemberMaritalStatus],
				--'N',							--[COBFlag],
				--								--[COBDate],
				--'ENG',						--[Language],
				P.Address,						--[PermanentStreetAddress],
				P.Address2,						--[PermanentStreetAddress2],
				P.City,							--[PermanentCity],
				P.State,						--[PermanentState],
				P.Zip,							--[PermanentZipcode],
				P.Country,						--[PermanentCountryCode],
				Address = CASE D.SameAddressAsPerson		--[MailingStreetAddress1],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.Address
					END,
				Address2 = CASE D.SameAddressAsPerson		--[MailingStreetAddress2],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.Address2
					END,
				City = CASE D.SameAddressAsPerson			--[MailingCity],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.City
					END,
				State = CASE D.SameAddressAsPerson			--[MailingState],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.State
					END,
				Zip = CASE D.SameAddressAsPerson			--[MailingZipcode],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.Zip
					END,
				Country = CASE D.SameAddressAsPerson		--[MailingCountryCode],
					WHEN 1 THEN NULL
					WHEN 0 THEN D.Country
					END,
				HomePhone = CASE D.SameAddressAsPerson		--[HomePhoneNumber],
					WHEN 1 THEN P.HomePhone
					WHEN 0 THEN D.HomePhone
					END,
				--								--[DeathDate],
				--								--[XREFPayeeIndicator],
				--								--[XREFPayeeLastName],
				--								--[XREFPayeeFirstName],
				--								--[XREFPayeeSSN],
				--								--[DepartmentNbr],
				--								--[SubDepartmentNbr],
				' ',							--[MemberIndicator],
				DC.PCPName1,					--[PrimaryPhysicianMPINLocation],
				--								--[PrimaryPhysicianStartDate],
				--								--[PrimaryPhysicianStopDate],
				--DC.PCPName1,					--[PrimaryPhysicianIPA],
				--'72',							--[PrimaryPhysicianCurrentPatientIndicator],
				--								--[MedicareType],
				D.MedicareABeginDate,			--[MedicareAStartDate],
				D.MedicareAEndDate,				--[MedicareAStopDate],
				--D.MedicareBBeginDate,			--[MedicareBStartDate],
				--D.MedicareBEndDate,			--[MedicareBStopDate],
				--								--[SalaryYear],
				--								--[Salary],
				--								--[SalaryInAreaOOP],
				--								--[SalaryOutAreaOOP],
				--								--[SalaryInAreaDed],
				--								--[SalaryOutAreaDed],
				--								--[ComUtil1],
				--								--[ComUtil2],
				--								--[MemberUtility1],
				--								--[SpecialUtility1],
				'HMO',							--[CoverageType],
	--			DC.CoverageBeginDate,			--[CoverageStartDate],
				[dbo].[mapMaxDate](
									CAST(DC.[CoverageBeginDate] AS datetime), 
									CAST(PROD.[ProductPlanStartDate] AS datetime)
									),	--[CoverageStartDate],
				DC.CoverageEndDate,				--[CoverageEndDate],
				--								--[CoveragePaidThruDate],
				'0702960',						--[StructureField1],
				'0702960',						--[StructureField2],
				'0001',							--[StructureField3],
				'0001',							--[StructureField4],
				'VE',							--[StructureField5],
				--								--[StructureField6],
				--								--[StructureField7],
				--								--[StructureField8],
				--								--[StructureField9],
				--								--[StructureField10],
				PC.eeCoverageLevelsID,			--[MembersCovered],
				--'TY',							--[COBRAIndicatorCancelReason],
				--								--[EligUtil1],
				--								--[EligUtil2],
				--								--[EligUtil3],
				--								--[EligLongUtil1],
				--								--[LifeFlatAmount],
				--								--[LifeBenefitFactor],
				--								--[RiderDepFlag],
				--								--[RiderCriticalIllness],
				'RX2',							--[CoverageType2],
	--			DC.CoverageBeginDate,			--[CoverageStartDate2],
				[dbo].[mapMaxDate](
									CAST(DC.[CoverageBeginDate] AS datetime), 
									CAST(PROD.[ProductPlanStartDate] AS datetime)
									),	--[CoverageStartDate2],
				DC.CoverageEndDate,				--[CoverageEndDate2],
				--								--[CoveragePaidThruDate2],
				'0702960',						--[StructureField12],
				'0702960',						--[StructureField22],
				'0001',							--[StructureField32],
				'0001',							--[StructureField42],
				--'VE',							--[StructureField52],
				--								--[StructureField62],
				--								--[StructureField72],
				--								--[StructureField82],
				--								--[StructureField92],
				--								--[StructureField102],
				PC.eeCoverageLevelsID,			--[MembersCovered2],
				--'TY',							--[COBRAIndicatorCancelReason2],
				--								--[EligUtil12],
				--								--[EligUtil22],
				--								--[EligUtil32],
				--								--[EligLongUtil12],
				--								--[LifeFlatAmount2],
				--								--[LifeBenefitFactor2],
				--								--[RiderDepFlag2],
				--								--[RiderCriticalIllness2],
				'|',							--[EndOfRecordDelimiter],
				D.[eeDependentstatusID],		--[eeDependentstatusID],
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM 	Persons45 P 
				INNER JOIN PersonCoverage45 PC	
					ON P.PersonsID = PC.PersonsID
				INNER JOIN Dependents45	D	
					ON P.PersonsID = D.PersonsID
				INNER JOIN DependentCoverage45 DC 
					ON D.DependentsID = DC.DependentsID
					AND PC.PersonsCoverageID = DC.PersonsCoverageID
				INNER JOIN camProducts PROD 
					ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 
					ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		WHERE 	D.mapEmployersID = @intEmployersID
		AND		D.mapJobsID = @intJobsID
		AND		PROD.EmployerKey = '1'
		AND		OPT.EmployerKey = '1'
		--AND		D.IsBeneficiary != 1
		AND		(
				(PC.[CoverageEndDate] IS NULL) OR
				(PC.[CoverageEndDate] >= PROD.[ProductPlanStartDate])
				)
		)	


/***********************************************************************
Update the MedicareType
***********************************************************************/
UPDATE	DO
SET		MedicareType = 
			CASE 
				WHEN MedicareAStartDate IS NOT NULL AND MedicareBStartDate IS NULL THEN 'A'
				WHEN MedicareAStartDate IS NULL AND MEdicareBStartDate IS NOT NULL THEN 'B'
				WHEN MedicareAStartDate IS NOT NULL AND MedicareBStartDate IS NOT NULL THEN 'C'
			END
FROM	DataOutCUTXUHCC01Detail DO
WHERE	mapJobsID = @intJobsID
AND		(
			MedicareAStartDate IS NOT NULL OR
			MedicareBStartDate IS NOT NULL
		)


/***********************************************************************
Update the Dates to Last Friday
***********************************************************************/	
/*
UPDATE 	DO
SET 	CoverageStartDate = 
			CASE WHEN   CAST(DatePolicyNumber as datetime) > CAST(DatePlanVariation as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateMembersCoveredCode as datetime)
						THEN DatePolicyNumber
						
				WHEN    CAST(DatePlanVariation as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateMembersCoveredCode as datetime)
						THEN DatePlanVariation
						
				WHEN 	CAST(DateReportingCode as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateMembersCoveredCode as datetime)
						THEN DateReportingCode
						
				WHEN 	CAST(DatePlanCode as datetime) > CAST(DateMembersCoveredCode as datetime)
						THEN DatePlanCode
						
				ELSE 	DateMembersCoveredCode

				END
FROM	DataOutCUTXUHCC01Detail DO
WHERE 	mapJobsID = @intJobsID


UPDATE 	DO
SET 	CoverageStartDate = 
			CASE WHEN   CAST(DatePolicyNumber as datetime) > CAST(DatePlanVariation as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePolicyNumber as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePolicyNumber
						
				WHEN    CAST(DatePlanVariation as datetime) > CAST(DateReportingCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePlanVariation as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePlanVariation
						
				WHEN 	CAST(DateReportingCode as datetime) > CAST(DatePlanCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DateReportingCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DateReportingCode
						
				WHEN 	CAST(DatePlanCode as datetime) > CAST(DateMembersCoveredCode as datetime)
					AND CAST(DatePlanCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DatePlanCode
						
				WHEN 	CAST(DateMembersCoveredCode as datetime) > CAST(DateCancelReason as datetime)
						THEN DateMembersCoveredCode

				ELSE ISNULL(DateCancelReason, CoverageStartDate)
				
				END
FROM	DataOutCUTXUHCC01Detail DO
WHERE 	mapJobsID = @intJobsID
*/


IF @intAnnualEnrollment = 1
	BEGIN
		SELECT	@dteProductPlanStartDate = [ProductPlanStartDate]
		FROM	camProducts
		WHERE	[EmployersID] = @intEmployersID
		AND		[EmployerKey] = '1'
		
		UPDATE	DO
		SET		[CoverageStartDate] = [dbo].[mapMaxDate](CAST([CoverageStartDate] AS datetime), @dteProductPlanStartDate),
				[CoverageStartDate2] = [dbo].[mapMaxDate](CAST([CoverageStartDate2] AS datetime), @dteProductPlanStartDate)
		FROM	DataOutCUTXUHCC01Detail DO
		WHERE 	[mapJobsID] = @intJobsID
	END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

