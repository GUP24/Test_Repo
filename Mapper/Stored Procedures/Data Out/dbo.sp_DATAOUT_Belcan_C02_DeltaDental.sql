SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Belcan_C02_DeltaDental    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Belcan_C02_DeltaDental]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Belcan_C02_DeltaDental]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_Belcan_C02_DeltaDental] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

DECLARE @dtAEDate smalldatetime

SET @dtAEDate = '01/01/2003'

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 259
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	DataOutBelcanC02DeltaDental
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT 	INTO DataOutBelcanC02DeltaDental
(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		--[DependentsMapperID],
		[MapperID],
		[EmployeeSocialSecurityNumber],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[BirthDate],
		[GroupNumber],
		[Address1],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[AreaCode],
		[PhoneNumber],
		--[DentalType],
		--[Premium],
		--[ProviderNumber],
		--[SplitFamily],
		[EffectiveDate],
		--[Filler1],
		--[COBRA],
		--[DependentSocialSecurity],
		[RelationshipCode],
		--[DependentStatus],
		--[Filler2]
		[TerminationDate]
		--[ErrorFlag],
		--[ActionFlag] 
)
(
	SELECT	DISTINCT 
			P.mapEmployersID,				--[mapEmployersID],
			P.mapJobsID, 					--[mapJobsID],
			P.mapFileLoadLogID, 			--[mapFileLoadLogID],
			--								--[RecordID],
			P.PersonsID,					--[PersonsID],
			P.MapperID, 					--[PersonsMapperID],
			--								--[DependentsMapperID],
			P.MapperID,						--[MapperID],
			P.SSN,							--[EmployeeSocialSecurityNumber],
			P.LastName,						--[LastName],
			P.FirstName, 					--[FirstName],
			P.MiddleName,					--[MiddleInitial],
			P.eeGenderID,					--[Sex],
			P.DateOfBirth,					--[BirthDate],
			'9565' + 
			RIGHT(EL.[EmployerKey], 4),		--[GroupNumber],
			P.Address,						--[Address1],
			P.Address2,						--[Address2],
			P.City,							--[City],
			P.State,						--[State],
			P.Zip,							--[ZipCode],
			P.Zip,							--[ZipCodeExtension],
			P.HomePhone,					--[AreaCode],
			P.HomePhone,					--[PhoneNumber],
			--PC.eeCoverageLevelsID,		--[DentalType],
			--								--[Premium],
			--NULL,							--[ProviderNumber],
			--NULL,							--[SplitFamily],
			[EffectiveDate] =
				CASE
					-- WHEN PC.[CoverageBeginDate] > @dtAEDate THEN PC.[CoverageBeginDate]
					-- ELSE CAST(@dtAEDate AS varchar)
					WHEN PC.[CoverageBeginDate] > PROD.[ProductPlanStartDate] THEN PC.[CoverageBeginDate]
					ELSE CAST(PROD.[ProductPlanStartDate] AS varchar)
				END,						--[EffectiveDate],
			--								--[Filler1],
			--								--[COBRA],
			--NULL,							--[DependentSocialSecurity],
			'SU',							--[RelationshipCode],
			--NULL,							--[DependentStatus],
			--								--[Filler2],
			PC.CoverageEndDate				--[TerminationDate],
			--NULL,							--[ErrorFlag],
			--NULL							--[ActionFlag] 
	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL
				ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN PersonCoverage45 PC	
				ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD 
				ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 
				ON PC.OptionsID = OPT.OptionsID
				AND PC.ProductsID = OPT.ProductsID
	WHERE 	P.mapJobsID = @intJobsID
	AND		EL.[LocationFlag] = 0
	AND 	PROD.EmployerKey = '2'
	AND		OPT.OptOutFlag = 0
)
		

/************************************************************
--Insert new DEPENDENT Data 
************************************************************/
INSERT 	INTO DataOutBelcanC02DeltaDental
(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeSocialSecurityNumber],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[BirthDate],
		[GroupNumber],
		[Address1],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[AreaCode],
		[PhoneNumber],
		--[DentalType],
		--[Premium],
		--[ProviderNumber],
		--[SplitFamily],
		[EffectiveDate],
		--[Filler1],
		--[COBRA],
		[DependentSocialSecurity],
		[RelationshipCode],
		[DependentStatus],
		--[Filler2]
		[TerminationDate]
		--[ErrorFlag],
		--[ActionFlag] 
)
(
	SELECT	DISTINCT 
			D.mapEmployersID,				--[mapEmployersID],
			D.mapJobsID, 					--[mapJobsID],
			D.mapFileLoadLogID, 			--[mapFileLoadLogID],
			--								--[RecordID],
			D.PersonsID,					--[PersonsID],
			P.MapperID, 					--[PersonsMapperID],
			D.MapperID,						--[DependentsMapperID],
			D.MapperID,						--[MapperID],
			P.SSN,							--[EmployeeSocialSecurityNumber],
			D.LastName,						--[LastName],
			D.FirstName, 					--[FirstName],
			D.MiddleName,					--[MiddleInitial],
			D.eeGenderID,					--[Sex],
			D.DateOfBirth,					--[BirthDate],
			'9565' + 
			RIGHT(EL.[EmployerKey], 4),		--[GroupNumber],
			Address = 
				CASE D.SameAddressAsPerson		--[MailingStreetAddress1],
					WHEN 1 THEN P.Address
					WHEN 0 THEN D.Address
				END,
			Address2 = 
				CASE D.SameAddressAsPerson		--[MailingStreetAddress2],
					WHEN 1 THEN P.Address2
					WHEN 0 THEN D.Address2
				END,
			City = 
				CASE D.SameAddressAsPerson			--[MailingCity],
					WHEN 1 THEN P.City
					WHEN 0 THEN D.City
				END,
			State = 
				CASE D.SameAddressAsPerson			--[MailingState],
					WHEN 1 THEN P.State
					WHEN 0 THEN D.State
				END,
			Zip = 
				CASE D.SameAddressAsPerson			--[MailingZipcode],
					WHEN 1 THEN P.Zip
					WHEN 0 THEN D.Zip
				END,
			ZipExtension = 
				CASE D.SameAddressAsPerson			--[MailingZipcode],
					WHEN 1 THEN P.Zip
					WHEN 0 THEN D.Zip
				END,
			AreaCode = 
				CASE D.SameAddressAsPerson		--[HomePhoneNumber],
					WHEN 1 THEN P.HomePhone
					WHEN 0 THEN D.HomePhone
				END,
			HomePhone = 
				CASE D.SameAddressAsPerson		--[HomePhoneNumber],
					WHEN 1 THEN P.HomePhone
					WHEN 0 THEN D.HomePhone
				END,
			--PC.eeCoverageLevelsID,		--[DentalType],
			--								--[Premium],
			--NULL,							--[ProviderNumber],
			--NULL,							--[SplitFamily],
			[EffectiveDate] =
				CASE
					-- WHEN DC.[CoverageBeginDate] > @dtAEDate THEN DC.[CoverageBeginDate]
					-- ELSE CAST(@dtAEDate AS varchar)
					WHEN DC.[CoverageBeginDate] > PROD.[ProductPlanStartDate] THEN DC.[CoverageBeginDate]
					ELSE CAST(PROD.[ProductPlanStartDate] AS varchar)
				END,						--[EffectiveDate],
			--NULL,							--[Filler1],
			--								--[COBRA],
			D.SSN,							--[DependentSocialSecurity],
			D.eeDependentRelationID,		--[RelationshipCode],
			D.eeDependentStatusID,			--[DependentStatus],
			--NULL							--[Filler2],
			DC.[CoverageEndDate]			--[TerminationDate],
			--NULL,							--[ErrorFlag],
			--NULL							--[ActionFlag] 
	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL
				ON EL.[EmployersLocationID] = P.[EmployersLocationID]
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
	WHERE 	D.mapJobsID = @intJobsID
	AND		EL.[LocationFlag] = 0
	AND		PROD.EmployerKey = '2'
	AND		OPT.OptOutFlag = 0
	AND		D.IsBeneficiary != 1
)	



-- Update the ZipCodes
UPDATE	DataOutBelcanC02DeltaDental
SET		ZipCode = 
			CASE LEN(ZipCode)
				WHEN 5 THEN ZipCode
				ELSE LEFT(ZipCode, 5)
			END,
		ZipCodeExtension = 
			CASE LEN(ZipCodeExtension)
				WHEN 10 THEN RIGHT(ZipCodeExtension, 4)
				ELSE Null
			END
WHERE	mapJobsID = @intJobsID


-- Update the AreaCode
UPDATE	DataOutBelcanC02DeltaDental
SET		AreaCode = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(AreaCode))) >= 12 THEN LEFT(AreaCode, 3)
				ELSE AreaCode
			END,
		PhoneNumber = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PhoneNumber))) >= 12 THEN SUBSTRING(PhoneNumber, 5, 8)
				ELSE PhoneNumber
			END
WHERE	mapJobsID = @intJobsID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

