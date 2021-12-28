SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C04_GECapital    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_PLIC_C04_GECapital_v2]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_PLIC_C04_GECapital_v2]
GO


/****** Object:  Stored Procedure dbo.sp_DATAOUT_PLIC_C04_GECapital    Script Date: 11/8/2001 2:06:16 PM ******/
CREATE PROCEDURE [dbo].[sp_DATAOUT_PLIC_C04_GECapital_v2]
								(
								@intEmployersID int,
								@intJobsID as int,
								@intNextYearMode int
								)
AS

/*******************************************************************************
Document History

Date		Author					Description

08/27/2002	Christopher Richards	Created
02/26/2003	Christopher Richards	Only Pulling non-OptOut
07/07/2004	Thuy Bui				Modified
									Correction bug for mapping of LBClass, DNClass, WIClass, and DPClass fields
*******************************************************************************/

DECLARE	@dteTempDate as datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intNextYearMode 	int
	SET @intEmployersID 		= 49
	SET @intJobsID 				= 200
	SET	@intNextYearMode		= 0
*/


SET NOCOUNT ON

-- Purge the data for the load
DELETE	
FROM	DataOutPLICC04GECapital
WHERE	mapJobsID = @intJobsID

SELECT @dteTempDate = ProductPlanStartDate FROM camProducts WHERE EmployerKey = '2'

/************************************************************
-- Insert new PERSON Data for DataOutPLICC04GECapital
************************************************************/
INSERT INTO DataOutPLICC04GECapital
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[EffectiveDate],
		[TermDate],
		-- [RehireDate],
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
		[ClassDate],
		[LocationChangeDate],
		[DeathDate],
		[TerminationDate],
		--[LB13ChangeDate],
		--[LB13EndDate],
		--[LB23ChangeDate],
		--[LB23EndDate],
		--[Use13Or23],
		--[DN2ChangeDate],
		--[DN2EndDate],
		--[WI5ChangeDate],
		--[WI5EndDate],
		--[DP14ChangeDate],
		--[DP14EndDate],
		[RetirementDate],
		[HireDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT 
				P.[mapEmployersID],
				P.[mapJobsID],
				P.[mapFileLoadLogID],
				--[RecordID],
				P.[PersonsID],
				P.[MapperID],
				NULL					AS [DependentsMapperID],
				P.[MapperID],
				EL.EmployerKey,		-- LocationName
				OF1.EmployerKey,			-- PayrollCode
				P.eeClassID,				-- eeClassID
				OF3.EmployerKey,			-- Account
				P.LastName,
				P.FirstName,
				P.MiddleName,
				P.eeGenderID,
				P.DateOfBirth,	--CCR
				P.SSN,
				@dteTempDate,							-- [EffectiveDate]
				NULL, --ISNULL(P.DeathDate, P.TerminationDate),							-- [TermDate]
				--P.AdjustedHireDate,			-- [RehireDate]
				OF2.EmployerKey,			-- [CodeCode]
				OF7.EmployerKey,			-- [LocationCode]
				-- 							-- [LBChangeDate]
				-- 							-- [LBClass]
				-- 							-- [DNChangeDate]
				-- 							-- [DNClass]
				-- 							-- [DNOC]
				-- 							-- [WIChangeDate]
				-- 							-- [WIClass]
				-- 							-- [DPChangeDate]
				-- 							-- [DPClass]
				P.OrgDate1,					-- [ArrearsDate]
				P.[ClassDate],
				P.[LocationChangeDate],
				P.[DeathDate],
				P.[TerminationDate],
				--[LB13ChangeDate],
				--[LB13EndDate],
				--[LB23ChangeDate],
				--[LB23EndDate],
				--[Use13Or23],
				--[DN2ChangeDate],
				--[DN2EndDate],
				--[WI5ChangeDate],
				--[WI5EndDate],
				--[DP14ChangeDate],
				--[DP14EndDate],
				P.[RetirementDate],
				P.[HireDate],
				Null,						-- [ErrorFlag]
				Null						-- [ActionFlag]
		FROM 	Persons40 AS P
				INNER JOIN camEmployers E ON P.EmployersID = E.EmployersID
				INNER JOIN camEmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN PersonCoverage40 AS PC ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.EmployersID = E.EmployersID
											AND CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT ON PC.OptionsID = OPT.OptionsID
				INNER JOIN camOrgFieldsValues31 OF1 ON OF1.OrgFieldID = P.OrgField1ID
				INNER JOIN camOrgFieldsValues31 OF2 ON OF2.OrgFieldID = P.OrgField2ID
				INNER JOIN camOrgFieldsValues31 OF3 ON OF3.OrgFieldID = P.OrgField3ID
				INNER JOIN camOrgFieldsValues31 OF7 ON OF7.OrgFieldID = P.OrgField7ID
		WHERE	P.mapJobsID = @intJobsID
		AND		(
					(CP.EmployerKey = '13')					-- 13 == Group Life Product
				OR 	(CP.EmployerKey = '23')					-- 23 == Retiree Group Life Product
				OR 	(CP.EmployerKey = '2')					--  2 == Dental
				OR 	(CP.EmployerKey = '5')					--  5 == Weekly Indemnity, STD
				OR 	(CP.EmployerKey = '14')					-- 14 == Dependent Life
				)
		AND		OPT.OptOutFlag = 0		
		AND		PC.CoverageEndDate IS NULL
		)


/***********************************************************************************************
-- Update the Date Specific Fields on the Feed
***********************************************************************************************/
--LB13
UPDATE	GE
SET		LB13ChangeDate = PC.CoverageChangeDate,
		LB13EndDate = PC.CoverageEndDate,
		Use13Or23 = 13,
		LB13Option = CO.OptOutFlag
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
		INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '13'						-- 13 == Group Life Product
AND		(
			PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate != PC.CoverageBeginDate
		)


--LB23
UPDATE	GE
SET		LB23ChangeDate = PC.CoverageChangeDate,
		LB23EndDate = PC.CoverageEndDate,
		Use13Or23 = 23,
		LB23Option = CO.OptOutFlag
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '23'						-- 23 == Retiree Group Life Product
AND		(
			PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate != PC.CoverageBeginDate
		)


--DN2
UPDATE 	GE
SET		DN2ChangeDate = PC.CoverageChangeDate,
		DN2EndDate = PC.CoverageEndDate,
		DN2Option = CO.OptOutFlag
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '2'							-- 2 == Dental
AND		(
			PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate != PC.CoverageBeginDate
		)


--WI5
UPDATE 	GE
SET		WI5ChangeDate = PC.CoverageChangeDate,
		WI5EndDate = PC.CoverageEndDate,
		WI5Option = CO.OptOutFlag
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '5'							-- 3 == Weekly Indemnity - STD
AND		(
			PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate != PC.CoverageBeginDate
		)


--DP14
UPDATE 	GE
SET		DP14ChangeDate = PC.CoverageChangeDate,
		DP14EndDate = PC.CoverageEndDate,
		DP14Option = CO.OptOutFlag
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '14'							-- 14 == Dependent Life
AND		(
			PC.CoverageEndDate IS NULL
		OR	PC.CoverageEndDate != PC.CoverageBeginDate
		)


/*****************************************************************************************
-- Update Effective Date
*****************************************************************************************/
--Get the Current EffectiveDate
UPDATE	DO
/*
TNB 20040707 CODECHANGE
SET		EffectiveDate = CASE
							WHEN DO.ClassDate > DO.LocationChangeDate 
								AND	DO.ClassDate > @dteTempDate
								THEN DO.ClassDate
							WHEN DO.LocationChangeDate > @dteTempDate
								THEN DO.LocationChangeDate
							ELSE @dteTempDate
						END
*/
SET		EffectiveDate = [dbo].[mapMax3Date](
												CAST(DO.[ClassDate] AS datetime),
												CAST(DO.[LocationChangeDate] AS datetime),
												CAST(@dteTempDate AS datetime)
											)
FROM	DataOutPLICC04GECapital AS DO
WHERE	DO.[mapJobsID] = @intJobsID
		

/*
UPDATE	DO
SET		EffectiveDate = 
			CASE 
				WHEN	ISNULL(LB13ChangeDate, @dteTempDate)  > ISNULL(DN2ChangeDate, @dteTempDate)
					AND ISNULL(LB13ChangeDate, @dteTempDate) > ISNULL(WI5ChangeDate, @dteTempDate)
					AND ISNULL(LB13ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(LB13ChangeDate, @dteTempDate)
				WHEN 	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(WI5ChangeDate, @dteTempDate)
					AND	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(DN2ChangeDate, @dteTempDate)
				WHEN 	ISNULL(WI5ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(WI5ChangeDate, @dteTempDate)
				ELSE ISNULL(DP14ChangeDate, @dteTempDate)
			END
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 13

UPDATE	DO
SET		EffectiveDate = 
			CASE 
				WHEN	ISNULL(LB23ChangeDate, @dteTempDate) > ISNULL(DN2ChangeDate, @dteTempDate)
					AND ISNULL(LB23ChangeDate, @dteTempDate) > ISNULL(WI5ChangeDate, @dteTempDate)
					AND ISNULL(LB23ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(LB23ChangeDate, @dteTempDate)
				WHEN 	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(WI5ChangeDate, @dteTempDate)
					AND	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(DN2ChangeDate, @dteTempDate)
				WHEN 	ISNULL(WI5ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(WI5ChangeDate, @dteTempDate)
				ELSE ISNULL(DP14ChangeDate, @dteTempDate)
			END
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 23


UPDATE	DO
SET		EffectiveDate = 
			CASE 
				WHEN 	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(WI5ChangeDate, @dteTempDate)
					AND	ISNULL(DN2ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(DN2ChangeDate, @dteTempDate)
				WHEN 	ISNULL(WI5ChangeDate, @dteTempDate) > ISNULL(DP14ChangeDate, @dteTempDate)
					THEN ISNULL(WI5ChangeDate, @dteTempDate)
				ELSE ISNULL(DP14ChangeDate, @dteTempDate)
			END
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 IS NULL
*/


/*
SELECT @dteTempDate = ProductPlanStartDate FROM camProducts WHERE EmployerKey = '2'

UPDATE	DO
SET		EffectiveDate = @dteTempDate
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 13
AND		CAST(EffectiveDate as datetime) < @dteTempDate
AND		(
			([LB13ChangeDate] IS NOT NULL AND [LB13EndDate] IS NULL)
		OR	([DN2ChangeDate] IS NOT NULL AND [DN2EndDate] IS NULL)
		OR	([WI5ChangeDate] IS NOT NULL AND [WI5EndDate] IS NULL)
		OR	([DP14ChangeDate] IS NOT NULL AND [DP14EndDate] IS NULL)
		)

UPDATE	DO
SET		EffectiveDate = @dteTempDate
FROM	DataOutPLICC04GECapital DO
WHERE	mapJobsID = @intJobsID
AND		Use13Or23 = 23
AND		CAST(EffectiveDate as datetime) < @dteTempDate
AND		(
			([LB23ChangeDate] IS NOT NULL AND [LB23EndDate] IS NULL)
		OR	([DN2ChangeDate] IS NOT NULL AND [DN2EndDate] IS NULL)
		OR	([WI5ChangeDate] IS NOT NULL AND [WI5EndDate] IS NULL)
		OR	([DP14ChangeDate] IS NOT NULL AND [DP14EndDate] IS NULL)
		)
*/
/***********************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Life Insurance Election
***********************************************************************************************/
UPDATE 	GE
SET		LBChangeDate = 
			CASE 
				WHEN Use13Or23 = 13 THEN ISNULL(LB13EndDate, LB13ChangeDate)
				WHEN Use13Or23 = 23 THEN ISNULL(LB23EndDate, LB23ChangeDate)
			END,
		LBClass = 
			CASE 
				WHEN Use13Or23 = 23 THEN
					CASE 
						WHEN ISNULL([LB23Option], 0) = 0 THEN '01'
						ELSE 'N'
					END
				END
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapEmployersID = @intEmployersID


UPDATE 	GE
SET		LBClass = 
			CASE 
				WHEN ISNULL([LB13Option], 0) = 0 THEN 
					CASE 
						WHEN LEN(CO.[EmployerKey]) = 1 THEN '0' + CO.[EmployerKey]
						ELSE CO.[EmployerKey]
					END
				ELSE 'N'
			END
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
		LEFT JOIN camProducts 		AS CP ON CP.ProductsID = PC.ProductsID
		LEFT JOIN camOptions 		AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '13'						-- 13 == Group Life Product


--Clear the Action Flag
UPDATE	GE
SET		ActionFlag = NULL
FROM 	DataOutPLICC04GECapital AS GE
WHERE 	GE.mapJobsID = @intJobsID


/*************************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Dental Insurance Election
*************************************************************************************************/
UPDATE 	GE
SET		[DNChangeDate] = ISNULL(DN2EndDate,DN2ChangeDate),
		[DNClass] = 
			CASE 
				WHEN ISNULL([DN2Option], 0) = 0 THEN CAST(PC.[eeCoverageLevelsID] AS VARCHAR)
				ELSE 'N'
			END,
		[DNOC] = 
			CASE CO.EmployerKey
				WHEN '1' THEN '001'
				WHEN '2' THEN '001'
				WHEN '3' THEN '001'
				WHEN '4' THEN '001'
			END
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
		INNER JOIN camProducts 		AS CP ON CP.ProductsID = PC.ProductsID
		INNER JOIN camOptions 		AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '2'							-- 2 == Dental


/**********************************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Weekly Indemnity Insurance Election
***********************************************************************************************************/
UPDATE 	GE
SET		[WIChangeDate] = ISNULL(WI5EndDate, WI5Changedate),		
		[WIClass] = 
			CASE 
				WHEN ISNULL([WI5Option], 0) = 0 THEN CO.[EmployerKey]
				ELSE 'N'
			END
FROM 	DataOutPLICC04GECapital AS GE
		INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
		INNER JOIN camProducts 		AS CP ON CP.ProductsID = PC.ProductsID
		INNER JOIN camOptions 		AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '5'							-- 5 == Weekly Indemnity, STD


/********************************************************************************************************
-- Update existing PERSON Data for DataOutPLICC04GECapital, Employee's Dependent Life Insurance Election
********************************************************************************************************/
UPDATE 	GE
SET		[DPChangeDate] = ISNULL(DP14EndDate, DP14ChangeDate),		
		[DPClass] = 
			CASE 
				WHEN ISNULL([DP14Option], 0) = 0 THEN CO.[EmployerKey]
				ELSE 'N'
			END
FROM 	DataOutPLICC04GECapital AS GE
				INNER JOIN PersonCoverage40 AS PC ON GE.PersonsID = PC.PersonsID
				INNER JOIN camProducts AS CP ON CP.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS CO ON PC.OptionsID = CO.OptionsID
WHERE 	GE.mapEmployersID = @intEmployersID
AND		CP.EmployerKey = '14'							-- 14 == Dependent Life


/*****************************************************************
Update LTD Employees - For Opt Out
*****************************************************************/
-- Set Class Code to P == Premium Waiver for all LTD employees	
UPDATE	DataOutPLICC04GECapital
SET		LBClass = 
			CASE 
				WHEN LBClass = 'N' THEN NULL
				ELSE 'P'
			END,
		WIClass = 
			CASE 
				WHEN WIClass = 'N' THEN NULL
				ELSE 'P'
			END,
		DPClass = 
			CASE 
				WHEN DPClass = 'N' THEN NULL
				ELSE 'P'
			END
WHERE	eeClassID IN ('32', '33')	-- LTD employees class ids
AND		mapJobsID = @intJobsID



-- On the GE Finance Layout, if the employee has waived or declined dental,
-- then the option field would be space filled.
UPDATE	DataOutPLICC04GECapital
SET		DNOC = NULL
WHERE	(
			(DNOC = '000')
		OR 	(DNOC = '005')
		OR 	(DNOC = '006')
		)




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

