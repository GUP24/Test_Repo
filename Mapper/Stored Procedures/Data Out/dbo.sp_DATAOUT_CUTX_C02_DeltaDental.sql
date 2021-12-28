CREATE PROCEDURE stage.sp_DATAOUT_CUTX_C02_DeltaDental 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

/******************************************************************
Purpose :	This Proc will do a CUTX C02 Delta Dental pull

Inputs  :   	EmployersID
			JobID
		
Returns :   	None

History:	Hung Bui		??????		Created

		Thuy Bui		06/07/2004	Modified
		Do not pull old terms

		Nathan Johnson		07/27/2004	Modified
		Added mapping for 'Provider Number' (TD #1148).

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 17
SET	@intJobsID 			= 130

exec 	sp_DATAOUT_CUTX_C02_DeltaDental @intEmployersID, @intJobsID
*******************************************************************/

DECLARE @dteRefDate			datetime
DECLARE @dteBaseDate		datetime
DECLARE @dteLastFriday		datetime
DECLARE @intDayOfWeek		int
DECLARE @varReturn			varchar(255)

/*
	DECLARE @intEmployersID	int
	DECLARE	@intJobsID 		int
	
	SET @intEmployersID 	= 17
	SET @intJobsID 			= 130
*/

--Purge the data for the load
DELETE 	DataOutCuTxC02DeltaDental
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT 	INTO DataOutCuTxC02DeltaDental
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
		[DentalType],
		--[Premium],
		[ProviderNumber],
		--[SplitFamily],
		[EffectiveDate],
		[TerminationDate],
		--[COBRA],
		--[DependentSocialSecurity],
		[RelationshipCode],
		--[DependentStatus],
		[SubLocationNumber]
		--[Filler27],
		--[ErrorFlag],
		--[ActionFlag] 
		)
		(
		SELECT	DISTINCT 
				P.mapEmployersID,			--[mapEmployersID],
				P.mapJobsID, 				--[mapJobsID],
				P.mapFileLoadLogID, 			--[mapFileLoadLogID],
				--					--[RecordID],
				P.PersonsID,				--[PersonsID],
				P.MapperID, 				--[PersonsMapperID],
				--					--[DependentsMapperID],
				P.MapperID,				--[MapperID],
				P.SSN,					--[EmployeeSocialSecurityNumber],
				P.LastName,				--[LastName],
				P.FirstName, 				--[FirstName],
				P.MiddleName,				--[MiddleInitial],
				P.eeGenderID,				--[Sex],
				P.DateOfBirth,				--[BirthDate],
				Opt.EmployerKey,			--[GroupNumber],
				P.Address,				--[Address1],
				P.Address2,				--[Address2],
				P.City,					--[City],
				P.State,				--[State],
				P.Zip,					--[ZipCode],
				P.Zip,					--[ZipCodeExtension],
				P.HomePhone,				--[AreaCode],
				P.HomePhone,				--[PhoneNumber],
				PC.eeCoverageLevelsID,			--[DentalType],
				--					--[Premium],
				LEFT(PC.PCPName1, 6),			--[ProviderNumber],
				--NULL,					--[SplitFamily],
				PC.CoverageBeginDate,			--[EffectiveDate],
				PC.CoverageEndDate,			--[TerminationDate],
				--					--[COBRA],
				--NULL,					--[DependentSocialSecurity],
				'SU',					--[RelationshipCode],
				--NULL,					--[DependentStatus],
				'0001'					--[SubLocationNumber],
				--					--[Filler27],
				--NULL,					--[ErrorFlag],
				--NULL					--[ActionFlag] 
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC	ON 	P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 	ON 	PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 		ON 	PC.OptionsID = OPT.OptionsID
												AND PC.ProductsID = OPT.ProductsID
		WHERE 	PROD.EmployerKey = '2'
		--AND		OPT.EmployerKey '1'
		AND		OPT.OptOutFlag = 0
		AND 	P.mapJobsID = @intJobsID
		AND		(
					PC.[CoverageEndDate] IS NULL OR
					CAST(PC.[CoverageEndDate] AS datetime) >= CAST(PROD.[ProductPlanStartDate] AS datetime) 
				)
	)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC01UHCDetail
************************************************************/
INSERT 	INTO DataOutCuTxC02DeltaDental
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
		[DentalType],
		--[Premium],
		[ProviderNumber],
		--[SplitFamily],
		[EffectiveDate],
		[TerminationDate],
		--[COBRA],
		[DependentSocialSecurity],
		[RelationshipCode],
		[DependentStatus],
		[SubLocationNumber]
		--[Filler27],
		--[ErrorFlag],
		--[ActionFlag] 
		)
		(
		SELECT	DISTINCT 
				D.mapEmployersID,			--[mapEmployersID],
				D.mapJobsID, 				--[mapJobsID],
				D.mapFileLoadLogID, 			--[mapFileLoadLogID],
				--					--[RecordID],
				D.PersonsID,				--[PersonsID],
				P.MapperID, 				--[PersonsMapperID],
				D.MapperID,				--[DependentsMapperID],
				D.MapperID,				--[MapperID],
				P.SSN,					--[EmployeeSocialSecurityNumber],
				D.LastName,				--[LastName],
				D.FirstName, 				--[FirstName],
				D.MiddleName,				--[MiddleInitial],
				D.eeGenderID,				--[Sex],
				D.DateOfBirth,				--[BirthDate],
				Opt.EmployerKey,			--[GroupNumber],
				Address = CASE D.SameAddressAsPerson	--[MailingStreetAddress1],
					WHEN 1 THEN P.Address
					WHEN 0 THEN D.Address
					END,
				Address2 = CASE D.SameAddressAsPerson	--[MailingStreetAddress2],
					WHEN 1 THEN P.Address2
					WHEN 0 THEN D.Address2
					END,
				City = CASE D.SameAddressAsPerson	--[MailingCity],
					WHEN 1 THEN P.City
					WHEN 0 THEN D.City
					END,
				State = CASE D.SameAddressAsPerson	--[MailingState],
					WHEN 1 THEN P.State
					WHEN 0 THEN D.State
					END,
				Zip = CASE D.SameAddressAsPerson	--[MailingZipcode],
					WHEN 1 THEN P.Zip
					WHEN 0 THEN D.Zip
					END,
				ZipExtension = CASE D.SameAddressAsPerson	--[MailingZipcode],
					WHEN 1 THEN P.Zip
					WHEN 0 THEN D.Zip
					END,
				HomePhone = CASE D.SameAddressAsPerson		--[HomePhoneNumber],
					WHEN 1 THEN P.HomePhone
					WHEN 0 THEN D.HomePhone
					END,
				HomePhone = CASE D.SameAddressAsPerson		--[HomePhoneNumber],
					WHEN 1 THEN P.HomePhone
					WHEN 0 THEN D.HomePhone
					END,
				PC.eeCoverageLevelsID,			--[DentalType],
				--					--[Premium],
				LEFT(DC.PCPName1, 6),			--[ProviderNumber],
				--NULL,					--[SplitFamily],
				DC.CoverageBeginDate,			--[EffectiveDate],
				DC.CoverageEndDate,			--[TerminationDate],
				--					--[COBRA],
				D.SSN,					--[DependentSocialSecurity],
				D.eeDependentRelationID,		--[RelationshipCode],
				D.eeDependentStatusID,			--[DependentStatus],
				'0001'					--[SubLocationNumber],
				--					--[Filler27],
				--NULL,					--[ErrorFlag],
				--NULL					--[ActionFlag] 
		FROM 	Persons40 P 
				INNER JOIN PersonCoverage40 PC		ON 	P.PersonsID = PC.PersonsID
				INNER JOIN Dependents40	D			ON 	P.PersonsID = D.PersonsID
				INNER JOIN DependentCoverage40 DC 	ON 	D.DependentsID = DC.DependentsID
													AND PC.PersonsCoverageID = DC.PersonsCoverageID
				INNER JOIN camProducts PROD 		ON 	PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 			ON 	PC.OptionsID = OPT.OptionsID
													AND PC.ProductsID = OPT.ProductsID
		WHERE 	PROD.EmployerKey = '2'
		AND		OPT.OptOutFlag = 0
		--AND		D.IsBeneficiary <> 1
		AND		D.mapJobsID = @intJobsID
		AND		(
					DC.[CoverageEndDate] IS NULL OR
					CAST(DC.[CoverageEndDate] AS datetime) >= CAST(PROD.[ProductPlanStartDate] AS datetime) 
				)
		)	


--Update the ZipCodes
UPDATE	DataOutCuTxC02DeltaDental
SET	ZipCode = 
		CASE LEN(ZipCode)
			WHEN 5 THEN ZipCode
			ELSE LEFT(ZipCode, 5)
		END,
	ZipCodeExtension = CASE LEN(ZipCodeExtension)
				WHEN 10 THEN RIGHT(ZipCodeExtension, 4)
				ELSE Null
				END
WHERE	mapJobsID = @intJobsID



go
dba.stagetodbo
go
