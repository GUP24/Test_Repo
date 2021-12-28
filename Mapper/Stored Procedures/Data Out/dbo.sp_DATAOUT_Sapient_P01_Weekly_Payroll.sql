create procedure stage.sp_DATAOUT_Sapient_P01_Weekly_Payroll
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSapientP01WeeklyPayroll table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui			Created		08/20/2002

History :	Richard W Collins	Modified	07/25/2005
			Modified to pull only current coverage
			
			Richard W Collins	Modified	07/28/2005
			Modified to sent SSN instead of EmployerKey from Persons record 
			for ClockNum
			
			Richard W Collins	Modified	08/12/2005
			Removed TRUNCATE and replaced with Delete.
			
			Richard W Collins	Modified	01/23/2007 	TD #2094, BAEDI and ITG #46912
			Removed Product 50 from feed.
			
			Richard W Collins	Modified	12/26/2007	TD #2777 (BAEDI) and ITG #69392
			Remove Opt-Outs
			
			
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcBatchName	varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 18
	SET @intJobsID 				= 230
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutSapientP01WeeklyPayroll Table
DELETE 
FROM DataOutSapientP01WeeklyPayroll
WHERE	mapJobsID = @intJobsID


SET @vcBatchName = 'BenefitDeduction'

/************************************************************
-- Insert new Data 
************************************************************/
INSERT INTO DataOutSapientP01WeeklyPayroll
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[OrgField2ID],
		[ProductsID],
		[OptionsID],
		[CoverageEndDate],
		[eePersonStatusID],
		[PSIDBatchName],
		[EmployeeClockNumber],
		[DeductionCode],
		[DeductionAmount],
		[S1Code],
		[S2Code],
		[S3Code],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				Null,							-- [DependentsMapperID],
				OrgVal.[OrgField2ID],			-- [OrgField2ID],
				PROD.[EmployerKey],				-- [ProductsID],
				OPT.[EmployerKey],				-- [OptionsID],
				PC.[CoverageEndDate],			-- [CoverageEndDate],
				P.[eePersonStatusID],			-- [PersonStatusID],
				COFV.[EmployerKey] + @vcBatchName,	-- [PSIDBatchName],
				P.[SSN],						-- [EmployeeClockNumber],
				PROD.[EmployerKey],				-- [DeductionCode],
				CASE CAST(PROD.[EmployerKey] AS int)
					WHEN 50 THEN 
						CASE CAST(OPT.[OptOutFlag] AS int)
							WHEN 1 THEN '0'
							ELSE 
								CASE CHARINDEX('%', OPT.[OptionName]) 
									WHEN 0 THEN '0'
									ELSE SUBSTRING(OPT.[OptionName], 1, CHARINDEX('%', OPT.[OptionName]) - 1)
								END
						END
					WHEN 1 THEN
						CASE CAST(OPT.[EmployerKey] AS int)
							WHEN 99 THEN 
								CASE PROD.[TaxBasis]	
									WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									WHEN 1 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPre]))				-- [DeductionAmount] Pre  tax
									WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									ELSE CONVERT(varchar, ABS(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]))		-- [DeductionAmount] Both
								END
							ELSE
								CASE PROD.[TaxBasis]	
									WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									WHEN 1 THEN CONVERT(varchar, (-1 * ABS(PC.[PayPeriodCostPre])))				-- [DeductionAmount] Pre  tax
									WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
									ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		-- [DeductionAmount] Both
								END
						END
					ELSE 
						CASE PROD.[TaxBasis]	
							WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))							-- [DeductionAmount] Post tax
							WHEN 1 THEN CONVERT(varchar, (-1 * ABS(PC.[PayPeriodCostPre])))						-- [DeductionAmount] Pre  tax
							WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))							-- [DeductionAmount] Post tax
							ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])				-- [DeductionAmount] Both
						END
				END,
				PROD.[EmployerKey],				-- [S1Code],
				PROD.[EmployerKey],				-- [S2Code],
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN '0'
					WHEN PROD.EmployerKey = '1' AND OPT.EmployerKey = '99' THEN '0'
					ELSE 'D'
				END,							-- [S3Code],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonOrgValue45 AS OrgVal
					ON OrgVal.PersonsID = P.PersonsID
				INNER JOIN camOrgFieldsValues31 AS COFV
					ON COFV.OrgFieldID = OrgVal.OrgField2ID
				INNER JOIN camPayCycle AS Pay
					ON Pay.EmployersID = P.EmployersID
					AND Pay.PayCycleID = P.PayCycleID
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
		WHERE 	P.mapJobsID = @intJobsID
		AND		CAST(Pay.EmployerKey AS int) = 70
		AND		PC.[CoverageEndDate] IS NULL
		--TD#2094
		AND		PROD.[EmployerKey] != '50'
		--TD#2777
		AND		OPT.[OptOutFlag] = 0
	)
		


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutSapientP01WeeklyPayroll Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
