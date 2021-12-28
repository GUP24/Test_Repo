SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_Ptek_C03_Eyemed    Script Date: 4/5/2002 10:25:34 AM ******/
/******** File 	-  Ptek C03 Eyemed		******** 
 ******** Created By   - Christopher Richards	******** 
 ******** Date 	- 3/15/2002	 		********/

/*******************************************************************************
Document History

Date		Author			Description
09/20/2005	Thuy Bui		TD #170
							Stamp ProductBAFFCode w/ value to use in track changes sp_TC_StampTermDate
							
01/22/2007	Gopala			Added option 23 per TD #2089
*******************************************************************************/

--/***************************************************************/
--/****** Client specific Insert Statements From Clone Tables  ******/
--/****************************************************************/
   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Ptek_C03_Eyemed_2007]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Ptek_C03_Eyemed_2007]
GO

CREATE PROCEDURE [dbo].[sp_DATAOUT_Ptek_C03_Eyemed_2007] 
							(	
							@intEmployersID 	int,
							@intJobsID 			int,
							@intNextYearMode	int
							)


AS

DECLARE	@dteCoverageDate	datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE	@intJobsID  		int
	DECLARE	@intNextYearMode  	int
	
	SET 	@intEmployersID 	= 1
	SET 	@intJobsID 		= 108
	SET	@intNextYearMode	= 0
						
*/						

SET NOCOUNT ON


SELECT 	@dteCoverageDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '1'


--Purge the data for the load (Employee and Dependent
DELETE 	
FROM	DataOutPtekC03EyemedDetail
WHERE 	mapJobsID = @intJobsID



/************************************************************
--Insert new PERSON Data for DataOutPtekC03EyemedDetail
************************************************************/
INSERT 	INTO DataOutPtekC03EyemedDetail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		--[DependentsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[PlanCode],
		[MemberID],
		[FirstName],
		[MiddleInitial],
		[LastName],
		[AddressLine1],
		[AddressLine2],
		[City],
		[State],
		[ZipCode],
		[DateOfBirth],
		[BenefitOption],
		[GroupNo],
		[ResponsibleMemberID],
		[SSN],
		[Telephone],
		[Gender],
		--[Filler18],
		[BenefitEffectiveDate],
		[BenefitTermDate],
		[MemberType],
		[RelationshipCode],
		--[Filler23],
		--[UpdateAction],
		[Filler25],
		--[Filler26],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode]
		)
		(
		SELECT 	DISTINCT
				P.mapEmployersID,					--[mapEmployersID],
				P.mapJobsID,						--[mapJobsID],
				P.mapFileLoadLogID,					--[mapFileLoadLogID],
				--							----[RecordID],
				P.PersonsID,						--[PersonsID],
				--							----[DependentsID],
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'9682709',						--[PlanCode],
				P.SSN,							--[MemberID],
				P.FirstName,						--[FirstName],
				P.MiddleName,						--[MiddleInitial],
				P.LastName,						--[LastName],
				P.Address,						--[AddressLine1],
				P.Address2,						--[AddressLine2],
				P.City,							--[City],
				P.State,						--[State],
				P.Zip,							--[ZipCode],
				P.DateOfBirth,						--[DateOfBirth],
				'LEV1',							--[BenefitOption],
				EL.EmployerKey,						--[GroupNo],
				P.SSN,							--[ResponsibleMemberID],
				P.SSN,							--[SSN],
				P.HomePhone,						--[Telephone],
				P.eeGenderID,						--[Gender],
				--							----[Filler18],
				PC.CoverageBeginDate,					--[BenefitEffectiveDate],
				PC.CoverageEndDate,					--[BenefitTermDate],
				'S',							--[MemberType],
				'H',							--[RelationshipCode]
				--							----[Filler23],
				--							----[UpdateAction],
				EL.EmployerKey,				----[Filler25],
				--							----[Filler26],
				PROD.[EmployerKey],				--	[ProductBAFFCode],
				OPT.[EmployerKey],				--	[OptionBAFFCode],
				PC.[eeCoverageLevelsID]			--	[CoverageLevelBAFFCode]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation EL 	ON 	P.EmployersLocationID 	= 	EL.EmployersLocationID
				INNER JOIN PersonCoverage45 PC		ON 	P.PersonsID 			= 	PC.PersonsID
				INNER JOIN camProducts PROD 		ON 	PC.ProductsID 			= 	PROD.ProductsID
				INNER JOIN camOptions OPT 			ON 	PC.OptionsID 			= 	OPT.OptionsID
											AND PC.ProductsID = OPT.ProductsID
		WHERE 	PROD.EmployerKey = '1'	--This is Medical
		AND		OPT.EmployerKey IN ('17','22','19','23')
		--AND 	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
		AND		(PC.CoverageBeginDate <> PC.CoverageEndDate OR PC.CoverageEndDate IS NULL)
		AND		(PC.CoverageEndDate IS NULL OR PC.CoverageEndDate > @dteCoverageDate)  --This will get the Coverages > the Year Start Date
		AND 	P.mapJobsID = @intJobsID
		AND		PC.mapJobsID = @intJobsID)
		

/************************************************************
--Insert new DEPENDENT Data for DataOutPtekC03EyemedDetail
************************************************************/
INSERT 	INTO DataOutPtekC03EyemedDetail
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[DependentsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[PlanCode],
		[MemberID],
		[FirstName],
		[MiddleInitial],
		[LastName],
		[AddressLine1],
		[AddressLine2],
		[City],
		[State],
		[ZipCode],
		[DateOfBirth],
		[BenefitOption],
		[GroupNo],
		[ResponsibleMemberID],
		[SSN],
		[Telephone],
		[Gender],
		--[Filler18],
		[BenefitEffectiveDate],
		[BenefitTermDate],
		[MemberType],
		[RelationshipCode],
		--[Filler23],
		--[UpdateAction],
		[Filler25],
		--[Filler26],
		[DependentOrder],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode]
		)
		(
		SELECT	DISTINCT
				P.mapEmployersID,					--[mapEmployersID],
				P.mapJobsID,						--[mapJobsID],
				P.mapFileLoadLogID,					--[mapFileLoadLogID],
				--							----[RecordID],
				P.PersonsID,						--[PersonsID],
				D.DependentsID,						----[DependentsID],
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'9682709',						--[PlanCode],
				P.SSN,							--[MemberID],
				D.FirstName,
				D.MiddleName,
				D.LastName,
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
				D.DateOfBirth,						--[DateOfBirth],
				'LEV1',							--[BenefitOption],
				EL.EmployerKey,						--[GroupNo],
				P.SSN,							--[ResponsibleMemberID],
				D.SSN,							--[SSN],
				HomePhone = CASE D.SameAddressAsPerson			--[Telephone],
						WHEN 1 THEN P.HomePhone
						WHEN 0 THEN D.HomePhone
					END,						
				D.eeGenderID,
				--							--[Filler18],
				DC.CoverageBeginDate,					--[BenefitEffectiveDate],
				DC.CoverageEndDate,					--[BenefitTermDate],
				'D',							--[MemberType],
				CASE D.eeDependentRelationID
					WHEN 1 THEN 'C'
					WHEN 2 THEN 'S'
					ELSE 'O' END,					--[RelationshipCode],
				--							--[Filler23],
				--							--[UpdateAction],
				EL.EmployerKey,							--[Filler25],
				--							--[Filler26],
				D.DependentOrder,					--[DependentOrder]
				PROD.[EmployerKey],				--	[ProductBAFFCode],
				OPT.[EmployerKey],				--	[OptionBAFFCode],
				PC.[eeCoverageLevelsID]			--	[CoverageLevelBAFFCode]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation EL 	ON 	P.EmployersLocationID 	= 	EL.EmployersLocationID
				INNER JOIN PersonCoverage45 PC		ON 	P.PersonsID 			= 	PC.PersonsID
				INNER JOIN Dependents45	D			ON 	P.PersonsID 			= 	D.PersonsID
				INNER JOIN DependentCoverage45 DC 	ON 	D.DependentsID 			= 	DC.DependentsID
													AND PC.PersonsCoverageID 	= 	DC.PersonsCoverageID
				INNER JOIN camProducts PROD 		ON 	PC.ProductsID 			= 	PROD.ProductsID
				INNER JOIN camOptions OPT 			ON 	PC.OptionsID 			= 	OPT.OptionsID
													AND PC.ProductsID 			= 	OPT.ProductsID
		WHERE 	PROD.EmployerKey = '1'	--This is Medical
		AND		OPT.EmployerKey IN ('17','22','19','23')
		--AND 	(P.TerminationDate IS NULL OR P.TerminationDate > GetDate())
		AND		(DC.CoverageBeginDate <> DC.CoverageEndDate OR DC.CoverageEndDate IS NULL)
		AND		(DC.CoverageEndDate IS NULL OR DC.CoverageEndDate > @dteCoverageDate)  --This will get the Coverages > the Year Start Date
		AND		D.mapJobsID = @intJobsID
		AND 	P.mapJobsID = @intJobsID
		AND		PC.mapJobsID = @intJobsID
		AND 	DC.mapJobsID = @intJobsID)
	

/***********************************************************************
UPDATE The Member ID with the Dependent Order for the Dependents
***********************************************************************/
--Update the Spouse Dependent Order (2) to 1
UPDATE	DataOutPtekC03EyemedDetail
SET	DependentOrder = '1'
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	DependentOrder = '2'
AND	MemberType = 'D'


-- Append a Zero for DepOrder where Len = 1
UPDATE	DataOutPtekC03EyemedDetail
SET	DependentOrder = '0' + DependentOrder
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	LEN(DependentOrder) < 2
AND	MemberType = 'D'


--Update the MemberID to Append DepOrder to it for Dep's
UPDATE	DataOutPtekC03EyemedDetail
SET	MemberID = MemberID + DependentOrder
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID
AND	MemberType = 'D'


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

