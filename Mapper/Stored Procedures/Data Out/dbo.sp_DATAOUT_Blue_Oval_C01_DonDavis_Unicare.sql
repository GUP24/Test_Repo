/******** File 	-  Blue Oval C01 Unicare - Don Davis ******** 
 ******** Created By   - Christopher Richards	******** 
 ******** Date 	- 4/3/2002	 		********/

/*******************************************************************************
Document History

Date		Author			Description
4/3/2002	Christopher Richards

*******************************************************************************/

--/***************************************************************/
--/****** Client specific Insert Statements From Clone Tables  ******/
--/****************************************************************/
   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Blue_Oval_C01_DonDavis_Unicare]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Blue_Oval_C01_DonDavis_Unicare]
GO

CREATE PROCEDURE dbo.sp_DATAOUT_Blue_Oval_C01_DonDavis_Unicare (	@intEmployersID int,
									@intJobsID as int)
AS

DECLARE @varTableName 	varchar(30) 
DECLARE @varSQL 	varchar(1000)
DECLARE @intCvgCntr 	int
DECLARE @varCvgName 	varchar(30) 

/*
	DECLARE @intEmployersID int
	DECLARE	@intJobsID as int
	
	SET @intEmployersID = 55
	SET @intJobsID = 215
						
*/						

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutBlueOvalUnicareDetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutBlueOvalUnicareHeader
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID



/************************************************************
--Insert new PERSON Data for DataOutBlueOvalUnicareDetail (Persons)
************************************************************/
INSERT INTO DataOutBlueOvalUnicareDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	--[DependentsID],
	[PersonDependentType],
	[SubscriberID],
	[GroupNumber],
	[GroupNumberSuffix],
	--[ActionCode],
	[RelationshipCode],
	[RecordType],
	[BirthDate],
	[FirstName],
	[Initial],
	[LastName],
	[Sex],
	--[Filler12],
	[CoverageEffectiveDate],
	[CoverageTerminationDate],
	[CoverageTerminationCode],
	--[Filler16],
	[RetireDate],
	--[DependendentOnlyIndicator],
	--[Filler19],
	[ChangeEffectiveDate],
	--[Filler21],
	[MemberSSN],
	--[Filler23],
	[StreetAddress],
	[City],
	[State],
	[ZipCode],
	[ZipCode4],
	--[ZipCode2],
	--[InCareOf],
	[PhoneNumber],
	[PhoneNumberExtension],
	--[CountryCode],
	--[ForeignPostalCode],
	--[Filler35],
	--[NetworkID],
	--[Filler37],
	--[NetworkEffectiveDate],
	--[Filler39],
	--[DepartmentNumber],
	--[ClockNumber],
	--[DepartmentClockTermDate],
	--[ClaimCategory],
	--[ClaimReportingField1],
	--[ClaimReportingField2],
	--[ClaimReportingField3],
	--[Filler47],
	[CaseNumber],
	--[Filler49],
	--[TPDStatus],
	--[Filler51],
	--[ClientDataField],
	--[LateApplicantIndicator],
	--[Filler54],
	--[PreExistingIndicator],
	--[PreExistingEffectiveDate],
	--[CoordinationOfBenefits],
	--[DisabledIndicator],
	--[COBRAIndicator],
	--[COBRABeginDate],
	--[COBRAEndDate],
	--[COBRAEventCode],
	--[Filler63],
	--[VIPIndicator],
	--[Filler65],
	--[MedicalFlexSpending],
	--[DependentFlexSpendingAccount],
	--[MedicalSavingsAccount],
	--[Filler69],
	[ProductsID],
	[OptionsID],
	[EmployersLocationID])
	--[ErrorFlag],
	--[ActionFlag])
	(SELECT DISTINCT
		P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		
		P.PersonsID,
					--[DependentsID],
		'P',			--[PersonDependentType],
		P.SSN, 				--[SubscriberID],
		'13080',			--[GroupNumber],
		PROD.EmployerKey,	--[GroupNumberSuffix],
					--[ActionCode],
		'1',				--[RelationshipCode],
		'1',				--[RecordType],
		P.DateOfBirth,			--[BirthDate],
		P.FirstName,			--[FirstName],
		P.MiddleName, 			--[Initial],
		P.LastName,			--[LastName],
		P.eeGenderID,			--[Sex],
					--[Filler12],
		PC.CoverageBeginDate, 		--[CoverageEffectiveDate],
		PC.CoverageEndDate, 		--[CoverageTerminationDate],
		P.eePersonStatusID,		--[CoverageTerminationCode],
					--[Filler16],
		P.RetirementDate, 		--[RetireDate],
					--[DependendentOnlyIndicator],
					--[Filler19],
		PC.CoverageChangeDate,		--[ChangeEffectiveDate],
					--[Filler21],
		P.SSN,				--[MemberSSN],
					--[Filler23],
		ISNULL(P.Address,'') + ' ' + ISNULL(P.Address2,''),	--[StreetAddress],
		P.City,				--[City],
		P.State,			--[State],
		P.Zip,			--[ZipCode],
		P.Zip,			--[ZipCode4],
					--[ZipCode2],
					--[InCareOf],
		LTRIM(RTRIM(P.HomePhone)),			--[HomePhone],
		LTRIM(RTRIM(P.HomePhone)),			--[HomePhoneExtension],
					--[CountryCode],
					--[ForeignPostalCode],
					--[Filler35],
					--[NetworkID],
					--[Filler37],
					--[NetworkEffectiveDate],
					--[Filler39],
					--[DepartmentNumber],
					--[ClockNumber],
					--[DepartmentClockTermDate],
					--[ClaimCategory],
					--[ClaimReportingField1],
					--[ClaimReportingField2],
					--[ClaimReportingField3],
					--[Filler47],
		'0000130807',			--[CaseNumber],
					--[Filler49],
					--[TPDStatus],
					--[Filler51],
					--[ClientDataField],
					--[LateApplicantIndicator],
					--[Filler54],
					--[PreExistingIndicator],
					--[PreExistingEffectiveDate],
					--[CoordinationOfBenefits],
					--[DisabledIndicator],
					--[COBRAIndicator],
					--[COBRABeginDate],
					--[COBRAEndDate],
					--[COBRAEventCode],
					--[Filler63],
					--[VIPIndicator],
					--[Filler65],
					--[MedicalFlexSpending],
					--[DependentFlexSpendingAccount],
					--[MedicalSavingsAccount],
					--[Filler69],
		PROD.EmployerKey,
		OPT.EmployerKey,
		EL.EmployerKey		
					--[ErrorFlag],
					--[ActionFlag] 
	FROM 	Persons P INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	((PROD.EmployerKey = 1	--This is Medical
		AND	OPT.EmployerKey = 2)
		OR
		(PROD.EmployerKey = 2
		AND	OPT.EmployerKey IN (2,3)))
	AND	EL.EmployerKey in ('152016001','152016901')
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutBlueOvalUnicareDetail (Dependent)
************************************************************/
INSERT INTO DataOutBlueOvalUnicareDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[DependentsID],
	[PersonDependentType],
	[SubscriberID],
	[GroupNumber],
	[GroupNumberSuffix],
	--[ActionCode],
	[RelationshipCode],
	[RecordType],
	[BirthDate],
	[FirstName],
	[Initial],
	[LastName],
	[Sex],
	--[Filler12],
	[CoverageEffectiveDate],
	[CoverageTerminationDate],
	[CoverageTerminationCode],
	--[Filler16],
	--[RetireDate],
	--[DependendentOnlyIndicator],
	--[Filler19],
	[ChangeEffectiveDate],
	--[Filler21],
	[MemberSSN],
	--[Filler23],
	[StreetAddress],
	[City],
	[State],
	[ZipCode],
	[ZipCode4],
	--[ZipCode2],
	--[InCareOf],
	[PhoneNumber],
	[PhoneNumberExtension],
	--[CountryCode],
	--[ForeignPostalCode],
	--[Filler35],
	--[NetworkID],
	--[Filler37],
	--[NetworkEffectiveDate],
	--[Filler39],
	--[DepartmentNumber],
	--[ClockNumber],
	--[DepartmentClockTermDate],
	--[ClaimCategory],
	--[ClaimReportingField1],
	--[ClaimReportingField2],
	--[ClaimReportingField3],
	--[Filler47],
	[CaseNumber],
	--[Filler49],
	--[TPDStatus],
	--[Filler51],
	--[ClientDataField],
	--[LateApplicantIndicator],
	--[Filler54],
	--[PreExistingIndicator],
	--[PreExistingEffectiveDate],
	--[CoordinationOfBenefits],
	--[DisabledIndicator],
	--[COBRAIndicator],
	--[COBRABeginDate],
	--[COBRAEndDate],
	--[COBRAEventCode],
	--[Filler63],
	--[VIPIndicator],
	--[Filler65],
	--[MedicalFlexSpending],
	--[DependentFlexSpendingAccount],
	--[MedicalSavingsAccount],
	--[Filler69],
	[ProductsID],
	[OptionsID],
	[EmployersLocationID],
	[eeDependentStatusID])
	--[ErrorFlag],
	--[ActionFlag])
	(SELECT DISTINCT
		P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		D.DependentsID,			--[DependentsID],
		'D',				--[PersonDependentType],
		P.SSN, 				--[SubscriberID],
		'13080',			--[GroupNumber],
		PROD.EmployerKey,		--[GroupNumberSuffix],
					--[ActionCode],
		D.eeDependentRelationID,	--[RelationshipCode],
		'1',				--[RecordType],
		D.DateOfBirth,			--[BirthDate],
		D.FirstName,			--[FirstName],
		D.MiddleName, 			--[Initial],
		D.LastName,			--[LastName],
		D.Gender,			--[Sex],
					--[Filler12],
		DC.CoverageBeginDate, 		--[CoverageEffectiveDate],
		DC.CoverageEndDate, 		--[CoverageTerminationDate],
		P.eePersonStatusID,		--[CoverageTerminationCode],
					--[Filler16],
		--P.RetirementDate, 		--[RetireDate],
		--'Y',			--[DependendentOnlyIndicator],
					--[Filler19],
		DC.CoverageChangeDate,		--[ChangeEffectiveDate],
					--[Filler21],
		D.SSN,				--[MemberSSN],
					--[Filler23],
		Address = CASE D.SameAddressAsPerson
						WHEN 1 THEN ISNULL(P.Address,'') + ' ' + ISNULL(P.Address2,'')
						WHEN 0 THEN ISNULL(D.Address,'') + ' ' + ISNULL(D.Address2,'')
					END,
		City = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.City
				WHEN 0 THEN D.City
			END,
		State = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.State
				WHEN 0 THEN D.State
			END,
		ZIP = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
			END,
		ZIP = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Zip
				WHEN 0 THEN D.Zip
			END,
					--[ZipCode2],
					--[InCareOf],
		HomePhone = CASE D.SameAddressAsPerson
				WHEN 1 THEN LTRIM(RTRIM(P.HomePhone))
				WHEN 0 THEN LTRIM(RTRIM(D.HomePhone))
			END,
		HomePhone = CASE D.SameAddressAsPerson
				WHEN 1 THEN LTRIM(RTRIM(P.HomePhone))
				WHEN 0 THEN LTRIM(RTRIM(D.HomePhone))
			END,
					--[CountryCode],
					--[ForeignPostalCode],
					--[Filler35],
					--[NetworkID],
					--[Filler37],
					--[NetworkEffectiveDate],
					--[Filler39],
					--[DepartmentNumber],
					--[ClockNumber],
					--[DepartmentClockTermDate],
					--[ClaimCategory],
					--[ClaimReportingField1],
					--[ClaimReportingField2],
					--[ClaimReportingField3],
					--[Filler47],
		'0000130807',			--[CaseNumber],
					--[Filler49],
					--[TPDStatus],
					--[Filler51],
					--[ClientDataField],
					--[LateApplicantIndicator],
					--[Filler54],
					--[PreExistingIndicator],
					--[PreExistingEffectiveDate],
					--[CoordinationOfBenefits],
					--[DisabledIndicator],
					--[COBRAIndicator],
					--[COBRABeginDate],
					--[COBRAEndDate],
					--[COBRAEventCode],
					--[Filler63],
					--[VIPIndicator],
					--[Filler65],
					--[MedicalFlexSpending],
					--[DependentFlexSpendingAccount],
					--[MedicalSavingsAccount],
					--[Filler69],
		PROD.EmployerKey,
		OPT.EmployerKey,
		EL.EmployerKey,
		D.eeDependentStatusID
					--[ErrorFlag],
					--[ActionFlag] 
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN Dependents D		ON P.PersonsID = D.PersonsID
		INNER JOIN DependentCoverage	DC ON D.DependentsID = DC.DependentsID
						AND PC.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	((PROD.EmployerKey = 1	--This is Medical
		AND	OPT.EmployerKey = 2)
		OR
		(PROD.EmployerKey = 2
		AND	OPT.EmployerKey IN (2,3)))
	AND	EL.EmployerKey in ('152016001','152016901')
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND 	D.mapEmployersID = @intEmployersID
	AND	D.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID)


GO