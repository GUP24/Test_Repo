SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C03_VSP    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_BorderFoods_C06_StantonGroup_FSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_BorderFoods_C06_StantonGroup_FSA]
GO


CREATE PROCEDURE [dbo].[sp_DATAOUT_BorderFoods_C06_StantonGroup_FSA] 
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
			Hung Bui		05/01/2003		Modified
											Default @dteNextPayDate to
											one day after today

Notes:		

Sample:

exec 	sp_DATAOUT_BorderFoods_C06_StantonGroup_FSA 29, 359, -1
*******************************************************************/

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 29
	SET @intJobsID 				= 359
	SET @intFileLoadLogID		= -1
*/

DECLARE	@dteNextPayDate		datetime
DECLARE	@varLocation		varchar(255)
DECLARE	@varPayCycleID		varchar(255)

--Get the NextPayCycle Date
/*
SELECT 	TOP 1 
		@dteNextPayDate = PayrollSnapDate 
FROM 	camPayCalendar CAL
		INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
WHERE 	CAL.PayrollFeedDate <= GetDate()
--AND		CYC.EmployerKey = '2'
ORDER BY 
		PayrollFeedDate DESC
*/

SELECT 	@dteNextPayDate = DATEADD(d, 1, GETDATE())


--Purge the data for the load
DELETE 	
FROM	DataOutBorderFoodsC02StantonGroupFSA
WHERE 	mapJobsID = @intJobsID


/************************************************************
--Insert new PERSON Data for Subscriber
************************************************************/
INSERT	INTO DataOutBorderFoodsC02StantonGroupFSA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[ClientNumber],
		[Location],
		[Division],
		[SubDivision],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[SocialSecurityNumber],
		[EmployeeID],
		[Address1],
		[Address2],
		[Address3],
		[City],
		[StateCode],
		[ZipCode],
		[ZipPlus4],
		[PlanTypeCode],
		[PlanEffectiveDate],
		[TerminationDate],
		[LossOfCoverageDate],
		[PayrollEndingDate],
		[EmployeeAnnualContribution],
		[EmployerAnnualContribution],
		[EmployeePayPeriodContAmt],
		[EmployerPayPeriodContAmt],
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
				NULL,                                                 -- [ClientNumber]
				EL.EmployerKey,                                                     -- [Location]
				CLASS.EmployerKey,                                                     -- [Division]
				NULL,                                                  -- [SubDivision]
				P.[LastName],                                                     -- [LastName]
				P.[FirstName],                                                    -- [FirstName]
				P.MiddleName,                                                -- [MiddleInitial]
				P.SSN,                                         -- [SocialSecurityNumber]
				NULL,                                                   -- [EmployeeID]
				P.Address,                                                     -- [Address1]
				P.Address2,                                                     -- [Address2]
				NULL,                                                     -- [Address3]
				P.City,                                                         -- [City]
				P.State,                                                    -- [StateCode]
				P.Zip,                                                      -- [ZipCode]
				P.Zip,                                                     -- [ZipPlus4]
				PROD.EmployerKey,                                                 -- [PlanTypeCode]
				PC.CoverageBeginDate,                                            -- [PlanEffectiveDate]
				P.TerminationDate,                                              -- [TerminationDate]
				PC.CoverageEndDAte,                                           -- [LossOfCoverageDate]
				@dteNextPayDate,                                            -- [PayrollEndingDate]
				PC.GoalAmount,                                   -- [EmployeeAnnualContribution]
				NULL,                                   -- [EmployerAnnualContribution]
				[EmployeePayPeriodContAmt] = CASE
										WHEN PROD.EmployerKey = '19' THEN PIV.InfoField4
										WHEN PROD.EmployerKey = '20' THEN PIV.InfoField5
										END,                                     -- [EmployeePayPeriodContAmt]
				NULL,                                     -- [EmployerPayPeriodContAmt]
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
				INNER JOIN camClasses AS CLASS			ON P.eeClassID = CLASS.eeClassID
				INNER JOIN PersonInfoValue45 PIV		ON P.PersonsID = PIV.PersonsID
		WHERE	PROD.EmployerKey IN ('19','20')
		AND		OPT.OptOutFlag = 0
		AND		EL.EmployerKey IN ('SV2','BFI','BFO')
		)
		




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

