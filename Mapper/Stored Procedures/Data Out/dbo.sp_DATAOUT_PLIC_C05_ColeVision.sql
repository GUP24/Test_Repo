SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C05_ColeVision    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C05_ColeVision]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C05_ColeVision]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C05_ColeVision](@intEmployersID int,
							@intJobsID as int)
AS

DECLARE @varTableName 	varchar(30) 
DECLARE @varSQL 	varchar(1000)
DECLARE @intCvgCntr 	int
DECLARE @varCvgName 	varchar(30) 


SET NOCOUNT ON
SELECT @intCvgCntr = 1

--Purge the data for the load
DELETE 	DataOutPLICC05ColeVisionDetail
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

/************************************************************
--Insert new PERSON Data for DataOutPLICC05ColeVisionDetail
************************************************************/
INSERT INTO DataOutPLICC05ColeVisionDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	--[SubscriberMemberNumber],
	[SubscriberSSN],
	[SubscriberDOB],
	--[MemberNumber],
	[MemberSSN],
	[MemberRelationshipCode],
	[MemberTier],
	[MemberDOB],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleName],
	[MemberSalutation],
	--[MemberGeneration],
	--[MemberSuffix],
	[MemberAddressLine1],
	[MemberAddressLine2],
	[MemberCity],
	[MemberState],
	[MemberPostalCode],
	--[MemberCountryCode],
	[MemberAreaCode],
	[MemberPhone],
	[MemberWorkAreaCode],
	[MemberWorkPhone],
	[MemberWorkExtension],
	--[MemberEmail],
	[Gender],
	[MemberStatusCode],
	[EffectiveDate],
	[DisenrollDate],
	[MemberDeceasedDate],
	--[MemberClientCompanyCode],
	--[MemberClientDivisionCode],
	--[MemberClientDepartmentCode],
	--[MemberClientHMOCode],
	--[MemberClientGroupNumber],
	--[UserDefinedField1],
	--[UserDefinedField2],
	--[UserDefinedField3],
	--[UserDefinedField4],
	[MemberStudentCode],
	[MemberMaritalCode],
	--[DiagnosisCode1],
	--[DiagnosisCode2],
	--[DiagnosisCode3],
	--[DiagnosisCode4],
	--[DiagnosisCode5],
	--[DiagnosisCode6],
	--[Allowance1],
	--[RemainingAllowanceAmount1],
	--[Allowance2],
	--[RemainingAllowanceAmount2],
	[ProductsID],
	[OptionsID],
	[eeCoverageLevelsID],
	--[eeDependentRelationID],
	--[eeDependentStatusID],
	[EmployersLocation],
	[SubscriberFirstName],
	[SubscriberLastName])
	(SELECT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		--
		P.SSN,
		CONVERT(varchar,P.DateOfBirth,101),
		--
		P.SSN,
		'E',
		PC.eeCoverageLevelsID,
		CONVERT(varchar,P.DateOfBirth,101),
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.eeSalutationID,
		--
		--
		P.Address,
		P.Address2,
		P.City,
		P.State,
		P.Zip,
		--
		P.HomePhone,
		P.HomePhone,
		P.WorkPhone,
		P.WorkPhone,
		P.WorkPhone,
		--P.Email,
		P.eeGenderID,
		'E',
		CONVERT(varchar,PC.CoverageChangeDate,101),
		CONVERT(varchar,PC.CoverageEndDate,101),
		CONVERT(varchar,P.DeathDate,101),
		--EL.EmployerKey,
		--
		--
		--
		--
		--
		--
		--
		--
		'N',
		P.eeMaritalStatusID,
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		PROD.EmployerKey,
		OPT.EmployerKey,
		PC.eeCoverageLevelsID,
		--
		--
		EL.EmployerKey,
		--
		--
		P.FirstName,
		P.LastName
	FROM 	Persons P INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE 	PROD.EmployerKey = '3'	--This is Vision
	AND	OPT.EmployerKey = '1'
	AND	P.eeClassID <> 99
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPLICC05ColeVisionDetail (Depdendent)
************************************************************/
INSERT INTO DataOutPLICC05ColeVisionDetail
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	--[SubscriberMemberNumber],
	[SubscriberSSN],
	[SubscriberDOB],
	--[MemberNumber],
	[MemberSSN],
	[MemberRelationshipCode],
	[MemberTier],
	[MemberDOB],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleName],
	--[MemberSalutation],
	--[MemberGeneration],
	--[MemberSuffix],
	[MemberAddressLine1],
	[MemberAddressLine2],
	[MemberCity],
	[MemberState],
	[MemberPostalCode],
	--[MemberCountryCode],
	[MemberAreaCode],
	[MemberPhone],
	--[MemberWorkAreaCode],
	--[MemberWorkPhone],
	--[MemberWorkExtension],
	--[MemberEmail],
	[Gender],
	[MemberStatusCode],
	[EffectiveDate],
	[DisenrollDate],
	--[MemberDeceasedDate],
	--[MemberClientCompanyCode],
	--[MemberClientDivisionCode],
	--[MemberClientDepartmentCode],
	--[MemberClientHMOCode],
	--[MemberClientGroupNumber],
	--[UserDefinedField1],
	--[UserDefinedField2],
	--[UserDefinedField3],
	--[UserDefinedField4],
	[MemberStudentCode],
	[MemberMaritalCode],
	--[DiagnosisCode1],
	--[DiagnosisCode2],
	--[DiagnosisCode3],
	--[DiagnosisCode4],
	--[DiagnosisCode5],
	--[DiagnosisCode6],
	--[Allowance1],
	--[RemainingAllowanceAmount1],
	--[Allowance2],
	--[RemainingAllowanceAmount2],
	[ProductsID],
	[OptionsID],
	[eeCoverageLevelsID],
	[eeDependentRelationID],
	[eeDependentStatusID],
	[EmployersLocation],
	[SubscriberFirstName],
	[SubscriberLastName])
	(SELECT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		--
		P.SSN,
		CONVERT(varchar,P.DateOfBirth,101),
		--
		D.SSN,
		eeDependentRelationID = CASE D.eeDependentRelationID
				WHEN 2 THEN 'S'
				ELSE 'D'
			END,
		PC.eeCoverageLevelsID,
		CONVERT(varchar,D.DateOfBirth,101),
		D.LastName,
		D.FirstName,
		D.MiddleName,
		--
		--
		--
		Address = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address
				WHEN 0 THEN D.Address
			END,
		Address2 = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.Address2
				WHEN 0 THEN D.Address2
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
		--
		HomePhone = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.HomePhone
				WHEN 0 THEN D.HomePhone
			END,
		HomePhone = CASE D.SameAddressAsPerson
				WHEN 1 THEN P.HomePhone
				WHEN 0 THEN D.HomePhone
			END,
		--P.WorkPhone,
		--P.WorkPhone,
		--P.WorkPhone,
		--D.Email,
		D.Gender,
		'E',
		CONVERT(varchar,DC.CoverageChangeDate,101),
		CONVERT(varchar,DC.CoverageEndDate,101),
		--CONVERT(varchar,P.DeathDate,101),
		--EL.EmployerKey,
		--
		--
		--
		--
		--
		--
		--
		--
		D.eeDependentStatusID,
		D.eeMaritalStatusID,
		--
		--
		--
		--
		--
		--
		--
		--
		--
		--
		PROD.EmployerKey,
		OPT.EmployerKey,
		PC.eeCoverageLevelsID,
		D.eeDependentRelationID,
		D.eeDependentStatusID,
		EL.EmployerKey,
		--
		--
		P.FirstName,
		P.LastName
	FROM 	Persons P 
		INNER JOIN PersonCoverage PC	ON P.PersonsID = PC.PersonsID
		INNER JOIN Dependents	D	ON P.PersonsID = D.PersonsID
		INNER JOIN DependentCoverage DC ON D.DependentsID = DC.DependentsID
						AND PC.PersonsCoverageID = DC.PersonsCoverageID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID

	WHERE 	PROD.EmployerKey = '3'	--This is Vision
	AND 	OPT.EmployerKey = '1'
	AND	P.eeClassID <> 99
	AND 	CHARINDEX('-',EL.EmployerKey,1) = 0
	AND	D.mapJobsID = @intJobsID
	AND 	P.mapJobsID = @intJobsID
	AND	PC.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID)
	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

