CREATE PROCEDURE stage.sp_DATAOUT_Bombardier_P01_Payroll 
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :	This Proc will extract the Belcan P01 Payroll data


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/15/2002

History:	Hung Bui			12/15/2002		Created
			Hung Bui			01/22/2003		Modified
												Added code to comply w/ version 1.2 section 5.1
			Hung Bui			02/06/2003		Modified
												Section 5.1.1 Added Deduction Code for ProductsID 1 , 
												OptionsID 99 (Opt-out) in Column E												

Notes:		

Sample:

exec 	sp_DATAOUT_Bombardier_P01_Payroll 28, 326, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 28
	SET @intJobsID 				= 326
	SET @intFileLoadLogID		= -1
*/

--Purge the data for the load
DELETE 	
FROM	DataOutBombardierP01Payroll
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
--Insert new PERSON Data
************************************************************/
INSERT	INTO DataOutBombardierP01Payroll(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[LocationCode],
		-- [ProductsID1],
		-- [OptionsID1],
		-- [ProductsID8],
		-- [OptionsID8],
		-- [ProductsID14],
		-- [OptionsID14],
		-- [ProductsID16],
		-- [OptionsID16],
		-- [ProductsID18],
		-- [OptionsID18],
		-- [ProductsID19],
		-- [OptionsID19],
		-- [ProductsID20],
		-- [OptionsID20],
		-- [ProductsID43],
		-- [OptionsID43],
		-- [ProductsID45],
		-- [OptionsID45],
		-- [ProductsID50],
		-- [OptionsID50],
		[CompanyCode],
		[FileNumber],
		[Name],
		[SocialSecurity],
		-- [DeductionCode1],
		-- [DeductionAmount1],
		-- [DeductionFactor1],
		-- [DeductionCode8],
		-- [DeductionAmount8],
		-- [DeductionFactor8],
		-- [DeductionCode14],
		-- [DeductionAmount14],
		-- [DeductionFactor14],
		-- [DeductionCode16],
		-- [DeductionAmount16],
		-- [DeductionFactor16],
		-- [DeductionCode18],
		-- [DeductionAmount18],
		-- [DeductionFactor18],
		-- [DeductionCode19],
		-- [DeductionAmount19],
		-- [DeductionFactor19],
		-- [DeductionCode20],
		-- [DeductionAmount20],
		-- [DeductionFactor20],
		-- [DeductionCode43],
		-- [DeductionAmount43],
		-- [DeductionFactor43],
		-- [DeductionCode45],
		-- [DeductionAmount45],
		-- [DeductionFactor45],
		-- [DeductionCode50],
		-- [DeductionAmount50],
		-- [DeductionFactor50],
		-- [DeductionCode1H],
		-- [DeductionAmount1H],
		-- [DeductionFactor1H],
		-- [DeductionCode8H],
		-- [DeductionAmount8H],
		-- [DeductionFactor8H],
		-- [DeductionCode14H],
		-- [DeductionAmount14H],
		-- [DeductionFactor14H],
		-- [DeductionCode16H],
		-- [DeductionAmount16H],
		-- [DeductionFactor16H],
		-- [DeductionCode18H],
		-- [DeductionAmount18H],
		-- [DeductionFactor18H],
		-- [DeductionCode19H],
		-- [DeductionAmount19H],
		-- [DeductionFactor19H],
		-- [DeductionCode20H],
		-- [DeductionAmount20H],
		-- [DeductionFactor20H],
		-- [DeductionCode43H],
		-- [DeductionAmount43H],
		-- [DeductionFactor43H],
		-- [DeductionCode45H],
		-- [DeductionAmount45H],
		-- [DeductionFactor45H],
		-- [DeductionCode50H],
		-- [DeductionAmount50H],
		-- [DeductionFactor50H],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                   -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                                    		-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				EL.[EmployerKey],                                               -- [LocationCode]
				-- P.[ProductsID1],                                                -- [ProductsID1]
				-- P.[OptionsID1],                                                 -- [OptionsID1]
				-- P.[ProductsID8],                                                -- [ProductsID8]
				-- P.[OptionsID8],                                                 -- [OptionsID8]
				-- P.[ProductsID14],                                               -- [ProductsID14]
				-- P.[OptionsID14],                                                -- [OptionsID14]
				-- P.[ProductsID16],                                               -- [ProductsID16]
				-- P.[OptionsID16],                                                -- [OptionsID16]
				-- P.[ProductsID18],                                               -- [ProductsID18]
				-- P.[OptionsID18],                                                -- [OptionsID18]
				-- P.[ProductsID19],                                               -- [ProductsID19]
				-- P.[OptionsID19],                                                -- [OptionsID19]
				-- P.[ProductsID20],                                               -- [ProductsID20]
				-- P.[OptionsID20],                                                -- [OptionsID20]
				-- P.[ProductsID43],                                               -- [ProductsID43]
				-- P.[OptionsID43],                                                -- [OptionsID43]
				-- P.[ProductsID45],                                               -- [ProductsID45]
				-- P.[OptionsID45],                                                -- [OptionsID45]
				-- P.[ProductsID50],                                               -- [ProductsID50]
				-- P.[OptionsID50],                                                -- [OptionsID50]
				COFV.[EmployerKey],                                             -- [CompanyCode]
				P.[EmployerKey],                                                -- [FileNumber]
				P.[FirstName] + ' ' + ISNULL(P.[MiddleName], '') + ' ' + P.[LastName],      -- [Name]
				P.[SSN],                                             			-- [SocialSecurity]
				-- [DeductionCode1],
				-- [DeductionAmount1],
				-- [DeductionFactor1],
				-- [DeductionCode8],
				-- [DeductionAmount8],
				-- [DeductionFactor8],
				-- [DeductionCode14],
				-- [DeductionAmount14],
				-- [DeductionFactor14],
				-- [DeductionCode16],
				-- [DeductionAmount16],
				-- [DeductionFactor16],
				-- [DeductionCode18],
				-- [DeductionAmount18],
				-- [DeductionFactor18],
				-- [DeductionCode19],
				-- [DeductionAmount19],
				-- [DeductionFactor19],
				-- [DeductionCode20],
				-- [DeductionAmount20],
				-- [DeductionFactor20],
				-- [DeductionCode43],
				-- [DeductionAmount43],
				-- [DeductionFactor43],
				-- [DeductionCode45],
				-- [DeductionAmount45],
				-- [DeductionFactor45],
				-- [DeductionCode50],
				-- [DeductionAmount50],
				-- [DeductionFactor50],
				-- [DeductionCode1H],
				-- [DeductionAmount1H],
				-- [DeductionFactor1H],
				-- [DeductionCode8H],
				-- [DeductionAmount8H],
				-- [DeductionFactor8H],
				-- [DeductionCode14H],
				-- [DeductionAmount14H],
				-- [DeductionFactor14H],
				-- [DeductionCode16H],
				-- [DeductionAmount16H],
				-- [DeductionFactor16H],
				-- [DeductionCode18H],
				-- [DeductionAmount18H],
				-- [DeductionFactor18H],
				-- [DeductionCode19H],
				-- [DeductionAmount19H],
				-- [DeductionFactor19H],
				-- [DeductionCode20H],
				-- [DeductionAmount20H],
				-- [DeductionFactor20H],
				-- [DeductionCode43H],
				-- [DeductionAmount43H],
				-- [DeductionFactor43H],
				-- [DeductionCode45H],
				-- [DeductionAmount45H],
				-- [DeductionFactor45H],
				-- [DeductionCode50H],
				-- [DeductionAmount50H],
				-- [DeductionFactor50H],
				Null,                                                    		-- [ErrorFlag]
				Null                                                    		-- [ActionFlag]
		FROM 	Persons45 P 
				INNER JOIN camEmployersLocation AS EL
					ON EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonOrgValue45 AS OFV
					ON OFV.[PersonsID] = P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.[OrgFieldID] = OFV.[OrgField6ID]
				INNER JOIN PersonCoverage45 PC	
					ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD 
					ON PC.ProductsID = PROD.ProductsID
				INNER JOIN camOptions OPT 
					ON PC.OptionsID = OPT.OptionsID
					AND PC.ProductsID = OPT.ProductsID
		WHERE 	P.mapJobsID = @intJobsID
		AND		EL.[LocationFlag] = 0
		-- AND		OPT.[OptOutFlag] = 0
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 1 information
************************************************************/
UPDATE	DO
SET		[DeductionCode1] = [LocationCode],
		[ProductsID1] = PROD.[EmployerKey],
		[OptionsID1] = OPT.[EmployerKey],
		[DeductionAmount1] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '1'
-- AND		OPT.[OptOutFlag] = 0

UPDATE	DO
SET		[DeductionAmount1] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount1] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 8 information
************************************************************/
UPDATE	DO
SET		[DeductionCode8] = [LocationCode],
		[ProductsID8] = PROD.[EmployerKey],
		[OptionsID8] = OPT.[EmployerKey],
/*		[DeductionAmount8] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
										PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
			END	                                                		-- [DeductionAmount]
*/		[DeductionAmount8] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					(PC.[Volume]/1000)
			END,
		[DeductionFactor8] = OPT.[EmployerKey]
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '8'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount8] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount8] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 14 information
************************************************************/
UPDATE	DO
SET		[DeductionCode14] = [LocationCode],
		[ProductsID14] = PROD.[EmployerKey],
		[OptionsID14] = OPT.[EmployerKey],
/*		[DeductionAmount14] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
										PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
			END	                                                		-- [DeductionAmount]
*/		[DeductionAmount14] =
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE (PC.[Volume]/1000)
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '14'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount14] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount14] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 16 information
************************************************************/
UPDATE	DO
SET		[DeductionCode16] = [LocationCode],
		[ProductsID16] = PROD.[EmployerKey],
		[OptionsID16] = OPT.[EmployerKey],
		[DeductionAmount16] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '16'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount16] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount16] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 18 information
************************************************************/
UPDATE	DO
SET		[DeductionCode18] = [LocationCode],
		[ProductsID18] = PROD.[EmployerKey],
		[OptionsID18] = OPT.[EmployerKey],
		[DeductionAmount18] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '18'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount18] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount18] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 19 information
************************************************************/
UPDATE	DO
SET		[DeductionCode19] = [LocationCode],
		[ProductsID19] = PROD.[EmployerKey],
		[OptionsID19] = OPT.[EmployerKey],
		[DeductionAmount19] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '19'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount19] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount19] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 20 information
************************************************************/
UPDATE	DO
SET		[DeductionCode20] = [LocationCode],
		[ProductsID20] = PROD.[EmployerKey],
		[OptionsID20] = OPT.[EmployerKey],
		[DeductionAmount20] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '20'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount20] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount20] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 43 information
************************************************************/
UPDATE	DO
SET		[DeductionCode43] = [LocationCode],
		[ProductsID43] = PROD.[EmployerKey],
		[OptionsID43] = OPT.[EmployerKey],
		[DeductionAmount43] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '43'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount43] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount43] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 45 information
************************************************************/
UPDATE	DO
SET		[DeductionCode45] = [LocationCode],
		[ProductsID45] = PROD.[EmployerKey],
		[OptionsID45] = OPT.[EmployerKey],
		[DeductionAmount45] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0.00'
				ELSE
					CASE PROD.[TaxBasis]	
						WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
						WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
						ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
												PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
					END	                                                		-- [DeductionAmount]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '45'
-- AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[DeductionAmount45] = '0.00'
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[DeductionAmount45] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update ProductsID 50 information
************************************************************/
UPDATE	DO
SET		[DeductionCode50] = [LocationCode],
		[ProductsID50] = PROD.[EmployerKey],
		[OptionsID50] = OPT.[EmployerKey],
/*		[DeductionAmount50] = 
			CASE PROD.[TaxBasis]	
				WHEN 0 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				WHEN 1 THEN CONVERT(varchar, PC.[PayPeriodCostPre])		-- [DeductionAmount] Pre  tax
				WHEN 2 THEN CONVERT(varchar, PC.[PayPeriodCostPost])	-- [DeductionAmount] Post tax
				ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + 
										PC.[PayPeriodCostPost])			-- [DeductionAmount] Both
			END,	                                                		-- [DeductionAmount]
*/		[DeductionFactor50] = 
			CASE 
				WHEN OPT.[EmployerKey] = '99' THEN '0'
				ELSE OPT.[EmployerKey]
			END
FROM	DataOutBombardierP01Payroll AS DO
			INNER JOIN PersonCoverage45 PC	
				ON PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN camProducts PROD 
				ON PC.[ProductsID] = PROD.[ProductsID]
			INNER JOIN camOptions OPT 
				ON PC.[ProductsID] = OPT.[ProductsID]
				AND PC.[OptionsID] = OPT.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '50'
-- AND		OPT.[OptOutFlag] = 0

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
--		Update hidden columns information
************************************************************/
UPDATE	DO
SET		[DeductionCode1H] = [DeductionCode1],
		[DeductionAmount1H] = [DeductionAmount1],
		[DeductionFactor1H] = [DeductionFactor1],
		[DeductionCode8H] = [DeductionCode8],
		[DeductionAmount8H] = [DeductionAmount8],
		[DeductionFactor8H] = [DeductionFactor8],
		[DeductionCode14H] = [DeductionCode14],
		[DeductionAmount14H] = [DeductionAmount14],
		[DeductionFactor14H] = [DeductionFactor14],
		[DeductionCode16H] = [DeductionCode16],
		[DeductionAmount16H] = [DeductionAmount16],
		[DeductionFactor16H] = [DeductionFactor16],
		[DeductionCode18H] = [DeductionCode18],
		[DeductionAmount18H] = [DeductionAmount18],
		[DeductionFactor18H] = [DeductionFactor18],
		[DeductionCode19H] = [DeductionCode19],
		[DeductionAmount19H] = [DeductionAmount19],
		[DeductionFactor19H] = [DeductionFactor19],
		[DeductionCode20H] = [DeductionCode20],
		[DeductionAmount20H] = [DeductionAmount20],
		[DeductionFactor20H] = [DeductionFactor20],
		[DeductionCode43H] = [DeductionCode43],
		[DeductionAmount43H] = [DeductionAmount43],
		[DeductionFactor43H] = [DeductionFactor43],
		[DeductionCode45H] = [DeductionCode45],
		[DeductionAmount45H] = [DeductionAmount45],
		[DeductionFactor45H] = [DeductionFactor45],
		[DeductionCode50H] = [DeductionCode50],
		[DeductionAmount50H] = [DeductionAmount50],
		[DeductionFactor50H] = [DeductionFactor50]
FROM	DataOutBombardierP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Purge the data for the load.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data.'
			WHEN 3 THEN 'Error There was a Problem Update ProductsID 1 information.'
			WHEN 4 THEN 'Error There was a Problem Update ProductsID 8 information.'
			WHEN 5 THEN 'Error There was a Problem Update ProductsID 14 information.'
			WHEN 6 THEN 'Error There was a Problem Update ProductsID 16 information.'
			WHEN 7 THEN 'Error There was a Problem Update ProductsID 18 information.'
			WHEN 8 THEN 'Error There was a Problem Update ProductsID 19 information.'
			WHEN 9 THEN 'Error There was a Problem Update ProductsID 20 information.'
			WHEN 10 THEN 'Error There was a Problem Update ProductsID 43 information.'
			WHEN 11 THEN 'Error There was a Problem Update ProductsID 45 information.'
			WHEN 12 THEN 'Error There was a Problem Update ProductsID 50 information.'
			WHEN 13 THEN 'Error There was a Problem Update hidden columns information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
