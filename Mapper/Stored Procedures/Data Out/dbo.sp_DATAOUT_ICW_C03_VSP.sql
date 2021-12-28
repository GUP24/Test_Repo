SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_ICW_C03_VSP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_ICW_C03_VSP]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_ICW_C03_VSP] 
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

History:	Hung Bui		02/05/2003	Created

			Thuy Bui		05/24/2004	Do not pull old term date
			
			Thuy Bui		08/31/2006	TD #1605
										Document Revision # 2006.01
										Created By: Eric Vaughn
										On: 8/28/2006
										Details: Converted to new template.  Added new options to Options Table.  
										Changes are highlighted in green.
		
			Thuy Bui		11/15/2006	TD #1849
										Document Revision # 2007.01
										Created By: Eric Vaughn
										On: 11/14/2006
										Details: Updated Options table

Notes:		

Sample:

exec 	sp_DATAOUT_ICW_C03_VSP 25, 276, -1
*******************************************************************/

SET NOCOUNT ON

/*
DECLARE @intEmployersID		int
DECLARE	@intJobsID 			int
DECLARE	@intFileLoadLogID	int

SET @intEmployersID 		= 25
SET @intJobsID 				= 276
SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutICWC03VSPSubscriber
WHERE 	mapJobsID = @intJobsID

DELETE 	
FROM	DataOutICWC03VSPDependent
WHERE 	mapJobsID = @intJobsID


/************************************************************
		Insert new PERSON Data for Subscriber
************************************************************/
INSERT	INTO DataOutICWC03VSPSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[GENSectionID],
		[TableRecordID],
		[TransactionCode],
		[ControlNumber],
		[SSN],
		[LastName],
		[FirstName],
		[Gender],
		[FamilyIndicator],
		[Filler1],
		[DateOfBirth],
		[CoverageBeginDate],
		[CoverageEndDate],
		[DivisionCode],
		[CrossReferenceCode1],
		[CrossReferenceCode2],
		[Filler2],
		[Filler3],
		[ADRSectionID],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Country],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                          					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'GEN',                                               			-- [GENSectionID]
				'E',			                                                -- [TableRecordID]
				'R',                                            				-- [TransactionCode]
				'98658',                                              			-- [ControlNumber]
				P.[SSN],                                                        -- [SSN]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				CAST(P.[eeGenderID] AS varchar),                                -- [Gender]
				CAST(PC.[eeCoverageLevelsID] AS varchar),                       -- [FamilyIndicator]
				Null,                                          					-- [Filler1]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				CAST(PC.[CoverageBeginDate] AS varchar),                        -- [CoverageBeginDate]
				CAST(PC.[CoverageEndDate] AS varchar),                          -- [CoverageEndDate]
				'0001',                                               			-- [DivisionCode]
				Null,                                          					-- [CrossReferenceCode1]
				Null,                                          					-- [CrossReferenceCode2]
				Null,                                          					-- [Filler2]
				Null,                                          					-- [Filler3]
				'ADR',                                         					-- [ADRSectionID]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                                  -- [Phone]
				P.[Country],                                                    -- [Country]
				Null,                                          					-- [ErrorFlag]
				Null                                          					-- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage45 PC			ON 	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.PersonsID 				= 	P.PersonsID
				INNER JOIN camProducts PROD 			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.ProductsID 			= 	PC.ProductsID
														AND PROD.[EmployerKey]			= 	'1'					-- Medical/Vision
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														--	AND	OPT.[EmployerKey] 			IN 	('1', '4', '5', '6', '7', '8', '17', '18', '19', '20', '21', '22')
														AND	OPT.[EmployerKey] 			IN 	('44', '45', '46', '47', '48', '49', '50', '51', '56', '71', '73')
		WHERE 	P.mapJobsID = @intJobsID
		AND		(
					PC.[CoverageEndDate] IS NULL OR 
					CAST(PC.[CoverageEndDate] AS datetime) >= CAST(PROD.[ProductPlanStartDate] AS datetime)
				)
		)


/************************************************************
--Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutICWC03VSPDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[GenSectionID],
		[TableRecordID],
		[TransactionCode],
		[ControlNumber],
		[SubscriberSSN],
		[LastName],
		[FirstName],
		[Gender],
		[Filler1],
		[Relationship],
		[DateOfBirth],
		[CoverageBeginDate],
		[CoverageEndDate],
		[DivisionCode],
		[Filler2],
		[Filler3],
		[Filler4],
		[DependentSSN],
		[Filler5],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				Null,                                          					-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'GEN',                                               			-- [GenSectionID]
				'D',                                              				-- [TableRecordID]
				'R',				                                            -- [TransactionCode]
				'98658',                                              			-- [ControlNumber]
				P.[SSN],                                              			-- [SubscriberSSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				CAST(D.[eeGenderID] AS varchar),                                -- [Gender]
				Null,                                          					-- [Filler1]
				[Relationship] =
					CASE
						WHEN D.[eeDependentStatusID] IN (2, 4) THEN 'H'
						WHEN D.[eeDependentStatusID] = 3 THEN 'T'
						WHEN D.[eeDependentStatusID] = 1 THEN
							CASE
								WHEN D.[eeDependentRelationID] IN (2, 8) THEN 'S'
								WHEN D.[eeDependentRelationID] IN (1, 24, 27, 39, 40, 41) THEN 'C'
								ELSE NULL
							END
						ELSE NULL
					END,                     									-- [Relationship]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				DC.[CoverageBeginDate],                                         -- [CoverageBeginDate]
				DC.[CoverageEndDate],                                           -- [CoverageEndDate]
				'0001',                                          				-- [DivisionCode]
				Null,                                          					-- [Filler2]
				Null,                                          					-- [Filler3]
				Null,                                          					-- [Filler4]
				D.[SSN],                                               			-- [DependentSSN]
				Null,                                          					-- [Filler5]
				Null,                                          					-- [ErrorFlag]
				Null                                          					-- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND	EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage45 PC			ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.PersonsID 				= 	P.PersonsID
				INNER JOIN camProducts PROD 			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.ProductsID 			= 	PC.ProductsID
														AND PROD.[EmployerKey]			= 	'1'					-- Medical/Vision
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														--	AND	OPT.[EmployerKey] 			IN 	('1', '4', '5', '6', '7', '8', '17', '18', '19', '20', '21', '22')
														AND	OPT.[EmployerKey] 			IN 	('44', '45', '46', '47', '48', '49', '50', '51', '56', '71', '73')
				INNER JOIN Dependents45	D				ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.PersonsID 				= 	P.PersonsID
				INNER JOIN DependentCoverage45 DC 		ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
		WHERE 	P.mapJobsID = @intJobsID
		AND		(
					DC.[CoverageEndDate] IS NULL OR 
					CAST(DC.[CoverageEndDate] AS datetime) >= CAST(PROD.[ProductPlanStartDate] AS datetime)
				)
		)	


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

