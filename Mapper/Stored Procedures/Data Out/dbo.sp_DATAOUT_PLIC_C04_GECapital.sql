SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C04_GECapital    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C04_GECapital]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C04_GECapital]
GO


/******** File 			- DataOutInterface for COBRA	******** 
 ******** Created By   	- Hung Bui						******** 
 ******** Date 			- 11/06/2001	 				********/

/*******************************************************************************
Document History

Date		Author			Description

11/06/2001	Hung Bui		Created
11/07/2001	Hung Bui		Modified	Added more logic into the WHERE clause
12/12/2001	Hung Bui		Modified 	Added logic to pull Retiree Group Life Product also
							OR (CP.EmployerKey = '23')					-- 23 == Retiree Group Life Product
04/09/2002	Hung Bui		Modified	Added logic according to spec changed on version 1.11
04/12/2002	Hung Bui		Modified	Added logic according to spec changed on version 1.13
04/17/2002	Hung Bui		Modified	Modified logic regarding change date.
										ISNULL(, '') does not work right for date fields
08/24/2005	R. Collins		Modified	Removed TRUNCATE per TD #4018 
*******************************************************************************/

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C04_GECapital    Script Date: 11/8/2001 2:06:16 PM ******/
CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C04_GECapital](	@intEmployersID int,
								@intJobsID as int)
AS

SET NOCOUNT ON


-- Purge the data for the load
DELETE	
FROM	DataOutPLICC04GECapital
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data for DataOutPLICC04GECapital
************************************************************/
INSERT INTO DataOutPLICC04GECapital
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[LocationName],
	[PayrollCode],
	[eeClassID],
	[Account],
	[LastName],
	[FirstName],
	[MiddleInitial],
	[Sex],
	[DOB],
	[SSN],
	--[EffectiveDate],
	--[TermDate],
	[RehireDate],
	[CostCode],
	[LocationCode],
	-- [LBChangeDate],
	-- [LBClass],
	-- [DNChangeDate],
	-- [DNClass],
	-- [DNOC],
	-- [WIChangeDate],
	-- [WIClass],
	-- [DPChangeDate],
	-- [DPClass],
	[ArrearsDate],
	[ErrorFlag],
	[ActionFlag])
	(SELECT DISTINCT P.mapEmployersID,
		P.mapJobsID,
		P.mapFileLoadLogID,
		P.PersonsID,
		CAST(P.EmployersLocationID AS varchar),	-- LocationName
		P.OrgField1ID,
		P.eeClassID,	-- eeClassID
		P.OrgField3ID,
		P.LastName,
		P.FirstName,
		P.MiddleName,
		P.eeGenderID,
		--CAST(DATEPART(year, P.DateOfBirth) AS varchar) + 
		--RIGHT('0' + CAST(DATEPART(month, P.DateOfBirth) AS varchar), 2) + 
		--RIGHT('0' + CAST(DATEPART(day, P.DateOfBirth) AS varchar), 2),		
		P.DateOfBirth,	--CCR
		LEFT(P.SSN, 3) + SUBSTRING(P.SSN, 5, 2) + RIGHT(P.SSN, 4),
		
		/*[EffectiveDate] = 	
			CASE 
				WHEN P.TerminationDate IS NULL THEN (
													SELECT	MAX(CoverageBeginDate)
													FROM	PersonCoverage AS PC
													WHERE	PC.PersonsID = P.PersonsID
													)
				ELSE P.TerminationDate 								
			END,
		*/
--		CAST(DATEPART(year, GETDATE()) AS varchar) + '0101',
		
		--CAST(DATEPART(year, P.TerminationDate) AS varchar) + 
		--RIGHT('0' + CAST(DATEPART(month, P.TerminationDate) AS varchar), 2) + 
		--RIGHT('0' + CAST(DATEPART(day, P.TerminationDate) AS varchar), 2),		
		--P.TerminationDate, 	--CCR
		--CAST(DATEPART(year, P.AdjustedHireDate) AS varchar) + 
		--RIGHT('0' + CAST(DATEPART(month, P.AdjustedHireDate) AS varchar), 2) + 
		--RIGHT('0' + CAST(DATEPART(day, P.AdjustedHireDate) AS varchar), 2),		
		P.AdjustedHireDate,		--CCR
		P.OrgField2ID,
		P.OrgField7ID,
		-- CAST(DATEPART(year, PC.CoverageChangeDate) AS varchar) + 
		-- RIGHT('0' + CAST(DATEPART(month, PC.CoverageChangeDate) AS varchar), 2) + 
		-- RIGHT('0' + CAST(DATEPART(day, PC.CoverageChangeDate) AS varchar), 2),		
		-- PC.OptionsID,	-- LBClass
		-- Null,			-- DNChangeDate
		-- Null,			-- DNClass
		-- Null,			-- DNOC
		-- Null,			-- WIChangeDate
		-- Null,			-- WIClass
		-- Null,			-- DPChangeDate
		-- Null,			-- DPClass
		P.OrgDate1,			-- ArrearsDate
		Null,				-- ErrorFlag
		Null				-- ActionFlag
	FROM 	Persons AS P 
				INNER JOIN PersonCoverage AS PC ON P.mapEmployersID = PC.mapEmployersID
					AND P.PersonsID = PC.PersonsID
				INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
				INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
					AND CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
					AND CO.ProductsID = PC.ProductsID
					AND CO.OptionsID = PC.OptionsID
				INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE	P.mapEmployersID = @intEmployersID
	AND 	CHARINDEX('-', EL.EmployerKey, 1) = 0
	AND		(

				(
				(CP.EmployerKey = '13')					-- 13 == Group Life Product
--				AND (CO.EmployerKey != '10')			-- 10 == Company Paid Option (Excluding)
				)
			OR (CP.EmployerKey = '23')					-- 23 == Retiree Group Life Product
			OR (CP.EmployerKey = '2')					--  2 == Dental
			OR (CP.EmployerKey = '5')					--  5 == Weekly Indemnity, STD
			OR (CP.EmployerKey = '14')					-- 14 == Dependent Life
			)
	)
		


/*****************************************************************************************
-- Update Effective Date
*****************************************************************************************/

UPDATE 	GE
/*
SET		[EffectiveDate] = 	
			CASE 
				WHEN P.TerminationDate IS NULL THEN (
													SELECT	MAX(CoverageBeginDate)
													FROM	PersonCoverage AS PC
													WHERE	PC.PersonsID = P.PersonsID
													)
				ELSE P.TerminationDate 								
			END
*/
SET		[EffectiveDate] = 	(
							SELECT	MAX(CoverageBeginDate)
							FROM	PersonCoverage AS PC
									INNER JOIN camProducts PROD on PC.ProductsID = PROD.ProductsID
							WHERE	PC.PersonsID = P.PersonsID
							AND		(
										(
										(PROD.EmployerKey = '13')					-- 13 == Group Life Product
										)
									OR (PROD.EmployerKey = '23')					-- 23 == Retiree Group Life Product
									OR (PROD.EmployerKey = '2')					--  2 == Dental
									OR (PROD.EmployerKey = '5')					--  5 == Weekly Indemnity, STD
									OR (PROD.EmployerKey = '14')					-- 14 == Dependent Life
									)
							)
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN Persons AS P ON P.mapEmployersID = GE.mapEmployersID
					AND P.PersonsID = GE.PersonsID
				INNER JOIN PersonCoverage AS PC ON P.mapEmployersID = PC.mapEmployersID
					AND P.PersonsID = PC.PersonsID
				INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
				INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
					AND CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
					AND CO.ProductsID = PC.ProductsID
					AND CO.OptionsID = PC.OptionsID
				INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		(

				(
				(CP.EmployerKey = '13')					-- 13 == Group Life Product
				)
			OR (CP.EmployerKey = '23')					-- 23 == Retiree Group Life Product
			OR (CP.EmployerKey = '2')					--  2 == Dental
			OR (CP.EmployerKey = '5')					--  5 == Weekly Indemnity, STD
			OR (CP.EmployerKey = '14')					-- 14 == Dependent Life
			)





/*****************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Effective Date
*****************************************************************************************/
/*
UPDATE 	GE
--SET		[EffectiveDate] = CAST(DATEPART(year, GETDATE()) AS varchar) + '0101'
SET		[EffectiveDate] = 
			CASE WHEN CAST(TermDate as datetime) < CAST(E.CurrentYearPlanStartDate as datetime) THEN TermDate
			ELSE	E.CurrentYearPlanStartDate
			END										--CCR
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers E ON GE.mapEmployersID = CAST(E.EmployerKey as int)
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST([EffectiveDate] AS datetime) < CurrentYearPlanStartDate
--AND		(TermDate IS NULL OR TermDate >= CurrentYearPlanStartDate)

UPDATE 	GE
SET		LBChangeDate = 
			CASE WHEN CAST(TermDate as datetime) < CAST(E.CurrentYearPlanStartDate as datetime) THEN TermDate
			ELSE	E.CurrentYearPlanStartDate
			END										--CCR
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers E ON GE.mapEmployersID = CAST(E.EmployerKey as int)
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(LBChangeDate AS datetime) < CurrentYearPlanStartDate

UPDATE 	GE
SET		DNChangeDate = 
			CASE WHEN CAST(TermDate as datetime) < CAST(E.CurrentYearPlanStartDate as datetime) THEN TermDate
			ELSE	E.CurrentYearPlanStartDate
			END										--CCR
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers E ON GE.mapEmployersID = CAST(E.EmployerKey as int)
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DNChangeDate AS datetime) < CurrentYearPlanStartDate

UPDATE 	GE
SET		WIChangeDate = 
			CASE WHEN CAST(TermDate as datetime) < CAST(E.CurrentYearPlanStartDate as datetime) THEN TermDate
			ELSE	E.CurrentYearPlanStartDate
			END										--CCR
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers E ON GE.mapEmployersID = CAST(E.EmployerKey as int)
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(WIChangeDate AS datetime) < CurrentYearPlanStartDate

UPDATE 	GE
SET		DPChangeDate = 
			CASE WHEN CAST(TermDate as datetime) < CAST(E.CurrentYearPlanStartDate as datetime) THEN TermDate
			ELSE	E.CurrentYearPlanStartDate
			END										--CCR
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN camEmployers E ON GE.mapEmployersID = CAST(E.EmployerKey as int)
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DPChangeDate AS datetime) < CurrentYearPlanStartDate
*/

/************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Life Insurance Election
************************************************************/
-- HTB CODECHANGE 04/09/2002
UPDATE 	GE
SET		LBChangeDate = 
			CASE 
/*				WHEN P.TerminationDate IS NULL THEN PC.CoverageChangeDate --CCR CAST(DATEPART(year, PC.CoverageChangeDate) AS varchar) + 
								--RIGHT('0' + CAST(DATEPART(month, PC.CoverageChangeDate) AS varchar), 2) + 
								--RIGHT('0' + CAST(DATEPART(day, PC.CoverageChangeDate) AS varchar), 2)
				ELSE P.TerminationDate*/
				WHEN PC.CoverageEndDate IS NULL THEN PC.CoverageChangeDate --CCR 
				ELSE PC.CoverageEndDate
			END,		
		LBClass = 
			CASE 
				WHEN PC.CoverageEndDate IS NULL THEN	
							CASE CP.EmployerKey
								WHEN '23' THEN '01'
								ELSE CO.EmployerKey
							END
				--ELSE 'N'							
			END
FROM 	DataOutPLICC04GECapital AS GE
			INNER JOIN Persons AS P ON P.mapEmployersID = GE.mapEmployersID
				AND P.PersonsID = GE.PersonsID
			INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = GE.mapEmployersID
				AND PC.PersonsID = GE.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR) 
			INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		(
			(
			(CP.EmployerKey = '13')						-- 13 == Group Life Product
--			AND (CO.EmployerKey != '10')				-- 10 == Company Paid Option (Excluding)
			)
		OR (CP.EmployerKey = '23')						-- 23 == Retiree Group Life Product
		)

/************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Dental Insurance Election
************************************************************/
-- HTB CODECHANGE 04/09/2002
UPDATE 	GE
SET		[DNChangeDate] = 
			CASE 
/*				WHEN P.TerminationDate IS NULL THEN PC.CoverageChangeDate	--CCR CAST(DATEPART(year, PC.CoverageChangeDate) AS varchar) + 
								--RIGHT('0' + CAST(DATEPART(month, PC.CoverageChangeDate) AS varchar), 2) + 
								--RIGHT('0' + CAST(DATEPART(day, PC.CoverageChangeDate) AS varchar), 2)
				ELSE P.TerminationDate*/
				WHEN PC.CoverageEndDate IS NULL THEN PC.CoverageChangeDate	--CCR 
				ELSE PC.CoverageEndDate
			END,		
		[DNClass] = 
			CASE 
				WHEN PC.CoverageEndDate IS NULL THEN	CAST(PC.eeCoverageLevelsID AS VARCHAR)
				ELSE 'N'
			END,
		[DNOC] = 
			CASE CO.EmployerKey
				WHEN '1' THEN '003'
				WHEN '2' THEN '002'
				WHEN '3' THEN '001'
				WHEN '4' THEN '002'	--CCR
				ELSE '   '
			END
FROM 	DataOutPLICC04GECapital AS GE
			INNER JOIN Persons AS P ON P.mapEmployersID = GE.mapEmployersID
				AND P.PersonsID = GE.PersonsID
			INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = GE.mapEmployersID
				AND PC.PersonsID = GE.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		(CP.EmployerKey = '2')							-- 2 == Dental

/************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Weekly Indemnity Insurance Election
************************************************************/
-- HTB CODECHANGE 04/09/2002
UPDATE 	GE
SET		[WIChangeDate] = 
			CASE 
/*				WHEN P.TerminationDate IS NULL THEN PC.CoverageChangeDate 	--CCR CAST(DATEPART(year, PC.CoverageChangeDate) AS varchar) + 
								--RIGHT('0' + CAST(DATEPART(month, PC.CoverageChangeDate) AS varchar), 2) + 
								--RIGHT('0' + CAST(DATEPART(day, PC.CoverageChangeDate) AS varchar), 2)
				ELSE P.TerminationDate*/
				WHEN PC.CoverageEndDate IS NULL THEN PC.CoverageChangeDate 	--CCR 
				ELSE PC.CoverageEndDate
			END,		
		[WIClass] = 
			CASE 
				WHEN PC.CoverageEndDate IS NULL THEN	CO.EmployerKey
				ELSE 'N'
			END
FROM 	DataOutPLICC04GECapital AS GE
			INNER JOIN Persons AS P ON P.mapEmployersID = GE.mapEmployersID
				AND P.PersonsID = GE.PersonsID
			INNER JOIN PersonCoverage AS PC ON PC.mapEmployersID = GE.mapEmployersID
				AND PC.PersonsID = GE.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		(CP.EmployerKey = '5')							-- 5 == Weekly Indemnity, STD

/************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Dependent Life Insurance Election
************************************************************/
-- HTB CODECHANGE 04/12/2002
UPDATE 	GE
SET		[DPChangeDate] = 
			CASE 
/*				WHEN P.TerminationDate IS NULL THEN PC.CoverageChangeDate	--CCR CAST(DATEPART(year, PC.CoverageChangeDate) AS varchar) + 
								--RIGHT('0' + CAST(DATEPART(month, PC.CoverageChangeDate) AS varchar), 2) + 
								--RIGHT('0' + CAST(DATEPART(day, PC.CoverageChangeDate) AS varchar), 2)
				ELSE P.TerminationDate*/
				WHEN PC.CoverageEndDate IS NULL THEN PC.CoverageChangeDate	--CCR 
				ELSE PC.CoverageEndDate
			END,		
		[DPClass] = 
			CASE 
				WHEN PC.CoverageEndDate IS NULL THEN	CO.EmployerKey
				ELSE 'N'
			END
FROM 	DataOutPLICC04GECapital AS GE
			INNER JOIN Persons AS P ON P.mapEmployersID = GE.mapEmployersID
				AND P.PersonsID = GE.PersonsID
			INNER JOIN PersonCoverage AS PC ON GE.mapEmployersID = PC.mapEmployersID
				AND GE.PersonsID = PC.PersonsID
			INNER JOIN camEmployers AS E ON E.EmployerKey = CAST(GE.mapEmployersID AS VARCHAR)
			INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
				AND CP.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS CO ON CO.EmployersID = E.EmployersID
				AND CO.ProductsID = PC.ProductsID
				AND CO.OptionsID = PC.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		(CP.EmployerKey = '14')							-- 14 == Dependent Life




/***********************************************************************
UPDATE The Records to TermDate where populated and > TermDate
***********************************************************************/
/*
UPDATE 	GE
SET		[EffectiveDate] = TermDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(TermDate AS DateTime) < CAST([EffectiveDate] AS datetime)
AND		EffectiveDate IS NOT NULL

UPDATE 	GE
SET		LBChangeDate = TermDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(TermDate AS DateTime) < CAST(LBChangeDate AS datetime)
AND		LBChangeDate IS NOT NULL

UPDATE 	GE
SET		DNChangeDate = TermDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(TermDate AS DateTime) < CAST(DNChangeDate AS datetime)
AND		DNChangeDate IS NOT NULL

UPDATE 	GE
SET		WIChangeDate = TermDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(TermDate AS DateTime) < CAST(WIChangeDate AS datetime)
AND		WIChangeDate IS NOT NULL

UPDATE 	GE
SET		DPChangeDate = TermDate
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(TermDate AS DateTime) < CAST(DPChangeDate AS datetime)
AND		DPChangeDate IS NOT NULL
*/



/*****************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Effective Date
*****************************************************************************************/
UPDATE 	GE
SET		[TermDate] = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST([TermDate] AS datetime) < '1/1/2002'

UPDATE 	GE
SET		[EffectiveDate] = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST([EffectiveDate] AS datetime) < '1/1/2002'

UPDATE 	GE
SET		LBChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(LBChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		DNChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DNChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		WIChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(WIChangeDate AS datetime) < '1/1/2002'

UPDATE 	GE
SET		DPChangeDate = '1/1/2002'
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CAST(DPChangeDate AS datetime) < '1/1/2002'



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

