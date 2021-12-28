SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BorderFoods_C05_Alliance]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BorderFoods_C05_Alliance]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BorderFoods_C05_Alliance] 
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

exec 	sp_DATAOUT_BorderFoods_C05_Alliance	29, 342, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 342
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE
FROM	DataOutBorderFoodsC05Alliance401K
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutBorderFoodsC05Alliance401K --
************************************************************/
INSERT	INTO DataOutBorderFoodsC05Alliance401K(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SSN ],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateofBirth],
		[OriginalHireDate],
		[DateofHire],
		[DateofTerm],
		[Address1],
		[Address2],
		[City],
		[State],
		[Zip],
		[DeferralPercentage],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.PersonsID,                                                    -- [PersonsID]
				P.MapperID,                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.MapperID,                                                     -- [MapperID]
				P.SSN ,                                                          -- [SSN ]
				P.LastName,                                                     -- [LastName]
				P.FirstName,                                                    -- [FirstName]
				P.MiddleName,                                                -- [MiddleInitial]
				P.DateofBirth,                                                  -- [DateofBirth]
				P.[AdjustedHireDate],                                                   -- [OriginalHireDate]
				P.HireDate,                                                   -- [DateofHire]
				PC.CoverageEndDate, --P.TerminationDate,                                                   -- [DateofTerm]
				P.Address,                                                     -- [Address1]
				P.Address2,                                                     -- [Address2]
				P.City,                                                         -- [City]
				P.State,                                                        -- [State]
				P.Zip,                                                        -- [Zip]
				PC.Volume,                                           -- [DeferralPercentage]
				PC.ProductsID,                                             -- [CampusProductsID]
				PROD.EmployerKey,                                           -- [ProductEmployerKey]
				PC.OptionsID,                                              -- [CampusOptionsID]
				OPT.EmployerKey,                                            -- [OptionEmployerKey]
				PC.eeCoverageLevelsID,                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 			ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]
														AND OPT.[OptionsID] = PC.[OptionsID]
		WHERE	P.mapJobsID = @intJobsID
		AND		PROD.EmployerKey = '49'
		AND		OPT.OptOutFlag = 0
		--AND		PC.CoverageBeginDate >= PROD.ProductPlanStartDate
		)


UPDATE	DO
SET		DeferralPercentage = OPT.OptionName
FROM	DataOutBorderFoodsC05Alliance401K DO
		INNER JOIN camOptions AS OPT			ON DO.CampusOptionsID = OPT.OptionsID
WHERE	DO.OptionEmployerKey = '2'		



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

