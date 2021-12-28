SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BorderFoods_C01_SOMI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BorderFoods_C01_SOMI]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BorderFoods_C01_SOMI] 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		02/05/2003

History:	Hung Bui		02/05/2003		Created

Notes:		

Sample:

exec 	sp_DATAOUT_ICW_C03_VSP 25, 276, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 338
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutBorderFoodsC01SOMIEnrollee
WHERE 	mapJobsID = @intJobsID

DELETE 	
FROM	DataOutBorderFoodsC01SOMIDependent
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT	INTO DataOutBorderFoodsC01SOMIEnrollee(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[ActionCode],
	[EmployeeSSN],
	[EmployeeMemberID],
	[GroupNumber],
	[LastName],
	[FirstName],
	[Sex],
	[Filler9],
	[BirthDate],
	[EffectiveDate],
	[FamilyTerminationDate],
	[CommentCode],
	[MiddleInitial],
	[Location],
	[DependentMasterCoverage],
	[EmployeeBenefitClass],
	[SpouseBenefitClass],
	[DependentBenefitClass],
	[CurrentBenefitEffectiveDate],
	[EmploymentDate],
	[Filler22],
	[Salary],
	[Filler24],
	[ShortTermDisiblittyVolume],
	[Filler26],
	[Address1],
	[Address2],
	[City],
	[State],
	[ZipCode],
	[Phone],
	[PlanNumber],
	[Filler34],
	[COBDate],
	[Filler36],
	[Status],
	[IndividualTerminationDate],
	[Filler39],
	[VolumeEffectiveDate],
	[Filler41],
	[EnrolleeVariableField1],
	[EnrolleeVariableField2],
	[EnrolleeVariableField3],
	[EnrolleeVariableField4],
	[EnrolleeChangeReason],
	[ChangeSocialSecurityNumber],
	[Filler48],
	[CampusProductsID],
	[ProductEmployerKey],
	[CampusOptionsID],
	[OptionEmployerKey],
	[CampuseeCoverageLevelsID],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	--[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	NULL,                                                   -- [RecordType]
	NULL,                                                   -- [ActionCode]
	P.SSN,                                                  -- [EmployeeSSN]
	P.SSN,                                             -- [EmployeeMemberID]
	EL.EmployerKey,                                                  -- [GroupNumber]
	UPPER(P.[LastName]),                                                     -- [LastName]
	UPPER(P.[FirstName]),                                                    -- [FirstName]
	P.eeGenderID,                                                          -- [Sex]
	NULL,                                                      -- [Filler9]
	P.DateOfBirth,                                                    -- [BirthDate]
	PC.CoverageBeginDate,                                                -- [EffectiveDate]
	PC.[CoverageEndDate],                                        -- [FamilyTerminationDate]
	NULL,                                                  -- [CommentCode]
	P.MiddleName,                                                -- [MiddleInitial]
	CLASS.EmployerKey,                                                     -- [Location]
	PC.eeCoverageLevelsID,                                      -- [DependentMasterCoverage]
	OPT.EmployerKey,                                         -- [EmployeeBenefitClass]
	NULL,                                           -- [SpouseBenefitClass]
	NULL,                                        -- [DependentBenefitClass]
	PC.CoverageChangeDate,                                  -- [CurrentBenefitEffectiveDate]
	P.HireDate,                                               -- [EmploymentDate]
	NULL,                                                     -- [Filler22]
	NULL,                                                       -- [Salary]
	NULL,                                                     -- [Filler24]
	NULL,                                    -- [ShortTermDisiblittyVolume]
	NULL,                                                     -- [Filler26]
	P.Address,                                                     -- [Address1]
	P.Address2,                                                     -- [Address2]
	P.City,                                                         -- [City]
	P.State,                                                        -- [State]
	P.Zip,                                                      -- [ZipCode]
	NULL,                                                        -- [Phone]
	OPT.EmployerKey,                                                   -- [PlanNumber]
	NULL,                                                     -- [Filler34]
	NULL,                                                      -- [COBDate]
	NULL,                                                     -- [Filler36]
	NULL,                                                       -- [Status]
	PC.CoverageEndDate,                                    -- [IndividualTerminationDate]
	NULL,                                                     -- [Filler39]
	NULL,                                          -- [VolumeEffectiveDate]
	NULL,                                                     -- [Filler41]
	NULL,                                       -- [EnrolleeVariableField1]
	NULL,                                       -- [EnrolleeVariableField2]
	NULL,                                       -- [EnrolleeVariableField3]
	NULL,                                       -- [EnrolleeVariableField4]
	NULL,                                         -- [EnrolleeChangeReason]
	NULL,                                   -- [ChangeSocialSecurityNumber]
	NULL,                                                     -- [Filler48]
	PC.ProductsID,                                             -- [CampusProductsID]
	PROD.EmployerKey,                                           -- [ProductEmployerKey]
	PC.OptionsID,                                              -- [CampusOptionsID]
	OPT.EmployerKey,                                            -- [OptionEmployerKey]
	PC.eeCoverageLevelsID,                                     -- [CampuseeCoverageLevelsID]
	NULL,                                                    -- [ErrorFlag]
	NULL                                                   -- [ActionFlag]

	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
													AND OPT.[OptionsID] = PC.[OptionsID]
			INNER JOIN camClasses CLASS				ON P.eeClassID = CLASS.eeClassID
	WHERE 	P.mapJobsID = @intJobsID
	AND 	PROD.[EmployerKey] = '1'								-- Medical/Vision
	AND		OPT.OptOutFlag = 0
	AND		(	
				PC.CoverageEndDate IS NULL
			OR	PC.CoverageEndDate > PROD.ProductPlanStartDate
			)
	)
		

/************************************************************
--Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutBorderFoodsC01SOMIDependent(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[ActionCode],
	[EmployeeSocialSecurityNumber],
	[EmployeeMemberID],
	[GroupNumber],
	[LastName],
	[FirstName],
	[Sex],
	[BirthDate],
	[EffectiveDate],
	[TerminationDate],
	[Filler12],
	[StudentDate],
	[COBDate],
	[Relationship],
	[DependentSocialSecurityNumber],
	[Filler17],
	[CoverageStatus],
	[IndividualPlan],
	[Filler20],
	[BenefitClass],
	[Filler22],
	[CurrentBenefitEffectiveDate],
	[DependentVariableField1],
	[DependentVariableField2],
	[DependentVariableField3],
	[DependentVariableField4],
	[DependentChangeReason],
	[NewDependentSocialSecurityNumber],
	[NewDependentFirstName],
	[NewDependentBirthDate],
	[NewDependentSex],
	[Filler33],
	[CampusProductsID],
	[ProductEmployerKey],
	[CampusOptionsID],
	[OptionEmployerKey],
	[CampuseeCoverageLevelsID],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	--[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                                              -- [PersonsMapperID]
	D.[MapperID],                                           -- [DependentsMapperID]
	D.[MapperID],                                                     -- [MapperID]
	NULL,                                                   -- [RecordType]
	NULL,                                                   -- [ActionCode]
	P.SSN,                                 -- [EmployeeSocialSecurityNumber]
	P.SSN,                                             -- [EmployeeMemberID]
	EL.EmployerKey,                                                  -- [GroupNumber]
	UPPER(D.[LastName]),                                                     -- [LastName]
	UPPER(D.[FirstName]),                                                    -- [FirstName]
	D.eeGenderID,                                                          -- [Sex]
	D.DateOfBirth,                                                    -- [BirthDate]
	DC.CoverageBeginDate,                                                -- [EffectiveDate]
	DC.CoverageEndDate,                                              -- [TerminationDate]
	NULL,                                                     -- [Filler12]
	NULL,                                                  -- [StudentDate]
	NULL,                                                      -- [COBDate]
	D.eeDependentRelationID,                                                 -- [Relationship]
	D.SSN,                                -- [DependentSocialSecurityNumber]
	NULL,                                                     -- [Filler17]
	'y',                                               -- [CoverageStatus]
	NULL,                                               -- [IndividualPlan]
	NULL,                                                     -- [Filler20]
	NULL,                                                 -- [BenefitClass]
	NULL,                                                     -- [Filler22]
	DC.CoverageChangeDate,                                  -- [CurrentBenefitEffectiveDate]
	NULL,                                      -- [DependentVariableField1]
	NULL,                                      -- [DependentVariableField2]
	NULL,                                      -- [DependentVariableField3]
	NULL,                                      -- [DependentVariableField4]
	NULL,                                        -- [DependentChangeReason]
	NULL,                             -- [NewDependentSocialSecurityNumber]
	NULL,                                        -- [NewDependentFirstName]
	NULL,                                        -- [NewDependentBirthDate]
	NULL,                                              -- [NewDependentSex]
	NULL,                                                     -- [Filler33]
	PC.ProductsID,                                             -- [CampusProductsID]
	PROD.EmployerKey,                                           -- [ProductEmployerKey]
	PC.OptionsID,                                              -- [CampusOptionsID]
	OPT.EmployerKey,                                            -- [OptionEmployerKey]
	PC.eeCoverageLevelsID,                                     -- [CampuseeCoverageLevelsID]
	NULL,                                                    -- [ErrorFlag]
	NULL                                                   -- [ActionFlag]

	FROM 	Persons45 P 
			INNER JOIN camEmployersLocation AS EL	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
			INNER JOIN Dependents45	D				ON P.PersonsID = D.PersonsID
			INNER JOIN DependentCoverage45 DC 		ON D.DependentsID = DC.DependentsID
													AND PC.PersonsCoverageID = DC.PersonsCoverageID
			INNER JOIN camProducts PROD 			ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
													AND OPT.[OptionsID] = PC.[OptionsID]
	WHERE 	P.mapJobsID = @intJobsID
	AND 	PROD.EmployerKey = '1'								-- Medical/Vision
	AND		OPT.OptOutFlag = 0
	AND		(	
				DC.CoverageEndDate IS NULL
			OR	DC.CoverageEndDate > PROD.ProductPlanStartDate
			)
	)	

--Update the Coverage Level where Spouse
UPDATE	DO
SET		SpouseBenefitClass = EmployeeBenefitClass
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
		INNER JOIN DataOutBorderFoodsC01SOMIDependent DEP ON DO.MapperID = DEP.PersonsMapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DEP.Relationship = '2'

--Update the Coverage Level where Spouse
UPDATE	DO
SET		DependentBenefitClass = EmployeeBenefitClass
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
		INNER JOIN DataOutBorderFoodsC01SOMIDependent DEP ON DO.MapperID = DEP.PersonsMapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DEP.Relationship != '2'

--If the Employee is David Shores then Change his BenefitClass Information
UPDATE	DO
SET		EmployeeBenefitClass = '3003',
		SpouseBenefitClass = CASE WHEN SpouseBenefitClass IS NOT NULL THEN '3003'
								ELSE SpouseBenefitClass
								END,
		DependentBenefitClass = CASE WHEN DependentBenefitClass IS NOT NULL THEN '3003'
									ELSE DependentBenefitClass
									END
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
WHERE	DO.EmployeeSSN = '484-80-7112'



-- Update EffectiveDate where Same as Employee to NULL
UPDATE	D
SET		EffectiveDate = NULL
FROM	DataOutBorderFoodsC01SOMIDependent D
		INNER JOIN DataOutBorderFoodsC01SOMIEnrollee E ON D.PersonsID = E.PersonsID
WHERE	D.mapJobsID = @intJobsID
AND		DATEDIFF(d,CAST(D.EffectiveDate as datetime),CAST(E.EffectiveDate as datetime)) = 0


-- Update CoverageStatus to d for Handicap people
UPDATE	DO
SET		CoverageStatus = 'd'
FROM	DataOutBorderFoodsC01SOMIDependent DO
		INNER JOIN Dependents45 D on DO.MapperID = D.MapperID
WHERE	D.mapJobsID = @intJobsID
AND		D.eeDependentStatusID IN (2,4)


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

