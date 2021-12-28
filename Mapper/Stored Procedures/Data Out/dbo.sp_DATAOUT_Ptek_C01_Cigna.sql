SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Ptek_C01_Cigna    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Ptek_C01_Cigna]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Ptek_C01_Cigna]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_Ptek_C01_Cigna] (	@intEmployersID int,
						@intJobsID as int)
AS

DECLARE @varTableName 				varchar(30) 
DECLARE @varSQL 					varchar(1000)
DECLARE @intCvgCntr 				int
DECLARE @varCvgName 				varchar(30) 
DECLARE	@dteProductPlanStartDate	datetime

SET NOCOUNT ON
SELECT @intCvgCntr = 1

--Purge the data for the load
DELETE 	DataOutPtekC01CignaSubscriber
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

DELETE 	DataOutPtekC01CignaDependent
WHERE 	mapEmployersID = @intEmployersId
AND 	mapJobsID = @intJobsID

/************************************************************
--Insert new PERSON Data for DataOutPtekC01CignaSubscriber
************************************************************/
INSERT INTO [DataOutPtekC01CignaSubscriber] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[SubscriberKeyValue],
	[SubscriberLastName],
	[SubscriberFirstName],
	[SubscriberAddressStreet],
	[SubscriberAddressFiller8],
	[SubscriberAddressCity],
	[SubscriberAddressStateCode],
	[SubscriberAddressZipCode],
	[SubscriberDateOfBirth],
	[SubscriberSex],
	[SubscriberRelationShip],
	[EmployeeSalary],
	[HomePhoneNumber],
	[WorkPhoneNumber],
	[EmployeeLocation],
	[SubscriberMaritalStatus],
	[MedicalDivisionCode],
	[MedicalCoverageCode],
	[MedicalBenefitEffectiveDate],
	[MedicalBenefitCancellationDate],
	[Filler44],
	[ProductsID],
	[OptionsID],
	[eeCoverageLevelsID])
	(SELECT P.mapEmployersID,
			P.mapJobsID,
			P.mapFileLoadLogID,
			P.PersonsID,
			P.[MapperID],                                              -- [PersonsMapperID]
			NULL,                                           -- [DependentsMapperID]
			P.[MapperID],                                                     -- [MapperID]
			P.SSN,
			P.LastName,
			P.FirstName,
			P.Address,
			P.Address2,
			P.City,
			P.State,
			P.Zip,
			CONVERT(varchar,P.DateOfBirth,101),
			P.eeGenderID,
			P.eePersonStatusID,
			CAST(PSV.Salary2Value as varchar),
			P.HomePhone,
			P.WorkPhone,
			EL.EmployerKey,
			P.eeMaritalStatusID,
			EL.EmployerKey,
			PC.eeCoverageLevelsID,
			CONVERT(varchar, PC.CoverageChangeDate,101),
			CONVERT(varchar,PC.CoverageEndDate,101),
			EL.EmployerKey,
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID
	FROM 	Persons45 P 
			INNER JOIN PersonSalaryValue45 PSV ON P.PersonsID = PSV.PersonsID
			INNER JOIN PersonCoverage45 PC		ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD 		ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 			ON PC.OptionsID = OPT.OptionsID
												AND PC.ProductsID = OPT.ProductsID
			INNER JOIN camEmployersLocation EL 	ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE  	PROD.EmployerKey = '1'	--This is All the Medical Options
	AND		OPT.OptOutFlag = 0
	AND		(
				PC.CoverageBeginDate <> PC.CoverageEndDate 
			OR 	PC.CoverageEndDate IS NULL
			)
	AND 	P.mapEmployersID = @intEmployersID
	AND 	P.mapJobsID = @intJobsID
	AND		PC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPtekC01CignaDependent
************************************************************/
INSERT INTO [DataOutPtekC01CignaDependent] (
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordIdentifier],
	[SubscriberKeyValue],
	[SubscriberLastName],
	[SubscriberFirstName],
	[DependentFirstName],
	[DependentLastName],
	[DependentSex],
	[DependentDateOfBirth],
	[DependentRelationship],
	[DependentMedicalBenefitEffectiveDate],
	[DependentMedicalBenefitCancellationDate],
	[DependentSocialSecurityNumber],
	[ProductsID],
	[OptionsID],
	[eeCoverageLevelsID],
	[eeDependentStatusID])
	(SELECT D.mapEmployersID,
			D.mapJobsID,
			P.mapFileLoadLogID,
			D.PersonsID,
			P.[MapperID],                                              -- [PersonsMapperID]
			D.[MapperID],                                           -- [DependentsMapperID]
			D.[MapperID],                                                     -- [MapperID]
			D.DependentOrder,
			P.SSN,
			P.LastName,
			P.FirstName,
			D.FirstName,
			D.LastName,
			D.eeGenderID,
			CONVERT(varchar, D.DateOfBirth, 101),
			D.eeDependentRelationID,
			CONVERT(varchar(20),DC.CoverageChangeDate,101),
			CONVERT(varchar(20),DC.CoverageEndDate,101),
			D.SSN,
			PROD.EmployerKey,
			OPT.EmployerKey,
			PC.eeCoverageLevelsID,
			D.eeDependentStatusID
	FROM	Persons45 P	
			INNER JOIN PersonCoverage45 PC 		ON P.PersonsID = PC.PersonsID 
			INNER JOIN Dependents45 D 			ON P.PersonsID = D.PersonsID
			INNER JOIN DependentCoverage45 DC	ON PC.PersonsCoverageID = DC.PersonsCoverageID
												AND D.DependentsID = DC.DependentsID
			INNER JOIN camProducts PROD 		ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions OPT 			ON PC.OptionsID = OPT.OptionsID
												AND PC.ProductsID = OPT.ProductsID
	WHERE 	PROD.EmployerKey = '1'	--This is Medical
	AND		OPT.OptOutFlag = 0
	AND 	(
				DC.CoverageBeginDate <> DC.CoverageEndDate 
			OR 	DC.CoverageEndDate IS NULL
			)
	AND 	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND 	P.mapJobsID = @intJobsID
	AND		PC.mapJobsID = @intJobsID
	AND 	DC.mapJobsID = @intJobsID)
	

/***********************************************
Change their Date's to 1/1/2003
***********************************************/
SELECT	@dteProductPlanStartDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '1'


UPDATE	DataOutPtekC01CignaSubscriber
SET		MedicalBenefitEffectiveDate = @dteProductPlanStartDate
WHERE	mapJobsID = @intJobsID
AND		CAST(MedicalBenefitEffectiveDate as smalldatetime) < @dteProductPlanStartDate	
AND		(
			MedicalBenefitCancellationDate IS NULL
		OR	CAST(MedicalBenefitCancellationDate as smalldatetime) >= @dteProductPlanStartDate	
		)


UPDATE	DataOutPtekC01CignaDependent
SET		DependentMedicalBenefitEffectiveDate = @dteProductPlanStartDate	
WHERE	mapJobsID = @intJobsID
AND		CAST(DependentMedicalBenefitEffectiveDate as smalldatetime) < @dteProductPlanStartDate	
AND		(
			DependentMedicalBenefitCancellationDate IS NULL
		OR	CAST(DependentMedicalBenefitCancellationDate as smalldatetime) >= @dteProductPlanStartDate	
		)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

