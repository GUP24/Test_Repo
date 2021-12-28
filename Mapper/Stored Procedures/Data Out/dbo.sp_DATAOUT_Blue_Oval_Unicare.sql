
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Blue_Oval_Unicare]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Blue_Oval_Unicare]
GO

CREATE PROCEDURE dbo.sp_DATAOUT_Blue_Oval_Unicare 
									(	
									@intEmployersID 	int,
									@intJobsID 			int,
									@intMapEmployersID	int
									)
AS

/******************************************************************
Purpose :   This will Populate The DataOutBlueOvalUnicareDetail table

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
			intFileLoadLogID	@intFileLoadLogID
		
Returns :   None

Authors :	Christopher Richards	Created		
			Christopher Richards	Modified	4/18/2003
									Changed the update at the bottom
										to get the Group Number Suffix
*******************************************************************/

DECLARE @varTableName 		varchar(30) 
DECLARE @varSQL 			varchar(1000)
DECLARE @intCvgCntr 		int
DECLARE @varCvgName 		varchar(30) 

DECLARE	@varLargeOrSmall	varchar(100)

/*
	DECLARE @intEmployersID	int
	DECLARE	@intJobsID		int
	
	SET @intEmployersID 	= 55
	SET @intJobsID 			= 215
						
*/						

SET NOCOUNT ON

--Purge the data for the load
DELETE 	DataOutBlueOvalUnicareDetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID


exec	sp_mapGetDBRegValue @intMapEmployersID, @intJobsID, 'LargeOrSmall', @varLargeOrSmall OUTPUT


/************************************************************
--Insert new PERSON Data for DataOutBlueOvalUnicareDetail (Persons)
************************************************************/
INSERT INTO DataOutBlueOvalUnicareDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	--[DependentsMapperID],
	[MapperID],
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
	[Filler37],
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
			--[RecordID],									--[RecordID],
			P.PersonsID,
			P.MapperID,								--PersonsMapperID
			P.MapperID,								--MapperID
			--[DependentsID],								--[DependentsID],
			'P',											--[PersonDependentType],
			P.SSN, 											--[SubscriberID],
			SUBSTRING(OPT.PolicyNumber,1,5),				--[GroupNumber],
			NULL,											--[GroupNumberSuffix],
			--[ActionCode],									--[ActionCode],
			'1',											--[RelationshipCode],
			'1',											--[RecordType],
			P.DateOfBirth,									--[BirthDate],
			P.FirstName,									--[FirstName],
			P.MiddleName, 									--[Initial],
			P.LastName,										--[LastName],
			P.eeGenderID,									--[Sex],
															--[Filler12],
			PC.CoverageBeginDate, 							--[CoverageEffectiveDate],
			PC.CoverageEndDate, 							--[CoverageTerminationDate],
			P.eePersonStatusID,								--[CoverageTerminationCode],
															--[Filler16],
			P.RetirementDate, 								--[RetireDate],
															--[DependendentOnlyIndicator],
															--[Filler19],
			ChangeEffectiveDate = CASE WHEN P.LocationChangeDate > PC.CoverageChangeDate THEN P.LocationChangeDate
										ELSE PC.CoverageChangeDate
										END,							--[ChangeEffectiveDate],
															--[Filler21],
			P.SSN,											--[MemberSSN],
															--[Filler23],
			ISNULL(P.Address,'') + ' ' + ISNULL(P.Address2,''),	--[StreetAddress],
			P.City,											--[City],
			P.State,										--[State],
			P.Zip,											--[ZipCode],
			P.Zip,											--[ZipCode4],
															--[ZipCode2],
															--[InCareOf],
			LTRIM(RTRIM(P.HomePhone)),						--[HomePhone],
			LTRIM(RTRIM(P.HomePhone)),						--[HomePhoneExtension],
						--[CountryCode],
						--[ForeignPostalCode],
						--[Filler35],
						--[NetworkID],
			PC.PCPName1,			--[Filler37],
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
			OPT.PolicyNumber,			--[CaseNumber],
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
	FROM 	Persons45 P 
			INNER JOIN PersonCoverage45 PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
									AND PC.ProductsID = OPT.ProductsID
			INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		ISNULL(PC.[CoverageBeginDate], '') <> ISNULL(PC.[CoverageEndDate], '')
	AND		PROD.EmployerKey IN (1,2)
	AND		OPT.CarriersID = 34
	AND		OPT.OptOutFlag = 0
	AND		OPT.PolicyNumber IS NOT NULL
	AND		OPT.GroupNumber = @varLargeOrSmall
	)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutBlueOvalUnicareDetail (Dependent)
************************************************************/
INSERT INTO DataOutBlueOvalUnicareDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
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
	[Filler37],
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
			--[RecordID],
			P.PersonsID,
			P.MapperID,			--[PersonsMapperID],
			D.MapperID,			--[DependentsMapperID],
			D.MapperID,			--MapperID
			D.DependentsID,			--[DependentsID],
			'D',				--[PersonDependentType],
			P.SSN, 				--[SubscriberID],
			SUBSTRING(OPT.PolicyNumber,1,5),				--[GroupNumber],
			NULL,											--[GroupNumberSuffix],
			--[ActionCode],
			D.eeDependentRelationID,	--[RelationshipCode],
			'1',				--[RecordType],
			D.DateOfBirth,			--[BirthDate],
			D.FirstName,			--[FirstName],
			D.MiddleName, 			--[Initial],
			D.LastName,			--[LastName],
			D.eeGenderID,			--[Sex],
						--[Filler12],
			DC.CoverageBeginDate, 		--[CoverageEffectiveDate],
			DC.CoverageEndDate, 		--[CoverageTerminationDate],
			P.eePersonStatusID,		--[CoverageTerminationCode],
						--[Filler16],
			--P.RetirementDate, 		--[RetireDate],
			--'Y',			--[DependendentOnlyIndicator],
						--[Filler19],
			ChangeEffectiveDate = CASE WHEN P.LocationChangeDate > DC.CoverageChangeDate THEN P.LocationChangeDate
										ELSE DC.CoverageChangeDate
										END,							--[ChangeEffectiveDate],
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
			PC.PCPName1,			--[Filler37],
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
			OPT.PolicyNumber,			--[CaseNumber],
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
	FROM 	Persons45 P 
			INNER JOIN PersonCoverage45 PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN Dependents45 D		ON P.PersonsID = D.PersonsID
			INNER JOIN DependentCoverage45	DC ON D.DependentsID = DC.DependentsID
											AND PC.PersonsCoverageID = DC.PersonsCoverageID
			INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
									AND PC.ProductsID = OPT.ProductsID
			INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		ISNULL(DC.[CoverageBeginDate], '') <> ISNULL(DC.[CoverageEndDate], '')
	AND		PROD.EmployerKey IN (1,2)
	AND		OPT.CarriersID = 34
	AND		OPT.OptOutFlag = 0
	AND		OPT.PolicyNumber IS NOT NULL
	AND		OPT.GroupNumber = @varLargeOrSmall
	)


UPDATE	DO
SET		GroupNumberSuffix = SUBSTRING(ELO.EmployerKey,1,5)
FROM	DataOutBlueOvalUnicareDetail DO
		INNER JOIN camProducts PROD	ON DO.ProductsID = PROD.EmployerKey
		INNER JOIN camOptions OPT ON PROD.ProductsID = OPT.ProductsID
								AND DO.OptionsID = OPT.EmployerKey
		INNER JOIN camEmployersLocation EL ON DO.EmployersLocationID = EL.EmployerKey
		INNER JOIN camEmployersLocationOptions ELO ON EL.EmployersLocationID = ELO.EmployersLocationID
												AND OPT.OptionsID = ELO.OptionsID
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		LEN(ELO.EmployerKey) >= 5


UPDATE	DO
SET		DepartmentNumber = SUBSTRING(ELO.EmployerKey,6,10)
FROM	DataOutBlueOvalUnicareDetail DO
		INNER JOIN camProducts PROD	ON DO.ProductsID = PROD.EmployerKey
		INNER JOIN camOptions OPT ON PROD.ProductsID = OPT.ProductsID
								AND DO.OptionsID = OPT.EmployerKey
		INNER JOIN camEmployersLocation EL ON DO.EmployersLocationID = EL.EmployerKey
		INNER JOIN camEmployersLocationOptions ELO ON EL.EmployersLocationID = ELO.EmployersLocationID
												AND OPT.OptionsID = ELO.OptionsID
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		LEN(ELO.EmployerKey) >= 6

GO