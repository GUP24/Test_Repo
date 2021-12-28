CREATE PROCEDURE stage.sp_JobLogic_ICW_P01_Payroll
	( 
		@intEmployersID  	as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges	as int 
	) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Payroll deductions 
			data feed from Campus to ICW

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			07/18/2006

History:	Hung Bui			08/20/2002	Created
			Hung Bui			02/25/2003	Version 1.8. More changes
	
			Hung Bui			03/21/2003	Version 1.9. More changes

			Thuy Bui			09/30/2003	Version 2003.13
											Added Option 2 to Product 30

			Thuy Bui			01/06/2004	Version 2004.03

			Richard W Collins	11/29/2004	Error Out any Product 13 records which appear due to a change in Salary 
											(Volume) Per TD #2277

			Nathan Johnson		12/21/2004	Added product 6 (LTD) to the above exclusion per TD #2649.
			
			Thuy Bui			07/01/2005	Document Revision #2005.06 
											Updated Appendix A with flex id values.

			Thuy Bui			12/20/2005	TD #809, Document Revision #2005.09, Revised by:  Deirdre Dwane, On: 12/19/2005
											Details: Added New Flex ID’s for BC HDP ASITE=150910,  BC HDP CA ICW/ACORP=150911, and
											BC HDP OOS ICW/ACORP=150912  - Column E and D Modified and updated 2006 Schedule.

			Thuy Bui			01/28/2006	TD #982, ICW P01 added FlexID (153441)	
			
			Thuy Bui			05/11/2006	TD #1332, 
											ICW-P01-Payroll: Updated Options for Product 1 and 5 including Flex ID's
											
	Richard & Gopala			01/05/2007	TD #2045 and ITG #46912
											Added Code to map FlexIDs from carICWP01FlexID to DO Table
											
			Gopala				05/23/2007	TD #2227
											Added additional logic for FlexID mapping for 'ICW'
											
			Gopala				01/08/2007	TD #2790
											Corrected join logic in effective date track change logic
											to use the correct eeCoverageLevelsID.
											Used ISNULL conditions to verify inner joins.
											
			Gopala				01/30/2007	TD #2790
 											For Supplemental AD&D product IDs 7,10, and 11,  there should be a 
 											termination record sent for the old volume amount and the termination 
 											date should be 1 day prior to begin date on the new record. 
 											
 			Gopala				01/08/2009	TD #3355
 											Added additional mapping for CoverageLevel. Added Prod '8' for INSERT due to volume change.
 											Addded logic to include CostPerPay for ICW, AAI, ADD and 8 Products track changes
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 333
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_P01_Payroll]	@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@intTestMode,
											@intAuditMode,
											@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@varTableName			varchar(100)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 333
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_P01_Payroll'
SET	@varTableName = 'DataOutICWP01Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_ICW_P01_SemiMonthly_Payroll'

exec sp_DATAOUT_ICW_P01_SemiMonthly_Payroll		@intEmployersID, 
												@intJobsID,
												@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

/*************************************************************************
BUSINESS RULE
*************************************************************************/
-- TD #2045 
-- FlexID Codes

-- Product, Options and Class
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.[ProductsID] = car.[ProductsID]
			AND		DO.[OptionsID] 	= car.[OptionsID]
			AND		DO.[ClassID]	= car.[ClassID]
			AND		car.[Location]	= 'All'
WHERE	mapJobsID = @intJobsID
AND     DO.[ProductsID] not in ('AAI', 'ICW', 'ADD')
AND		ErrorFlag IS Null

-- Product, Options, Location and Class 
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.[ProductsID] = car.[ProductsID]
			AND		DO.[OptionsID] 	= car.[OptionsID]
			AND		DO.[ClassID]	= car.[ClassID]
			AND		DO.[Location]	= car.[Location]
WHERE	mapJobsID = @intJobsID
AND     DO.[ProductsID] not in ('AAI', 'ICW', 'ADD')
AND		ErrorFlag IS Null

-- Update for Prod 1, Opt 99, Location = ICW, EXP for states not in 'AL', 'AZ', 'CA', 'FL', 'IL', 'NV', 'UT'
UPDATE DO
SET  Code = '170276'
FROM	DataOutICWP01Payroll AS DO 
WHERE	mapJobsID = @intJobsID
AND     DO.[ProductsID] = '1' 
AND     DO.[OptionsID] = '99'
AND     DO.[Location] in ('ICW', 'EXP')
AND     DO.[State] not in ('AL', 'AZ', 'CA', 'FL', 'IL', 'NV', 'UT')
AND     DO.[Code] = '170273'
AND	DO.[ErrorFlag] IS Null

-- ICW Products
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
			AND		car.[OptionsID] 	<> '99'
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = 'ICW'
AND (DO.OptionsID14 <> '99'
OR DO.OptionsID16 <> '99'
OR DO.OptionsID18 <> '99')

UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
--			AND		DO.[OptionsID] 	= car.[OptionsID]
			AND		DO.[ClassID]	= car.[ClassID]
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = 'ICW'
AND DO.OptionsID14 = '99'
AND DO.OptionsID16 = '99'
AND DO.OptionsID18 = '99'

--TD #2227
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
			AND		car.[OptionsID] = '99'
			AND		DO.[ClassID]	= car.[ClassID]
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = 'ICW'
AND (DO.OptionsID14 = '99' or DO.OptionsID14 is NULL)
AND (DO.OptionsID16 = '99' or DO.OptionsID16 is NULL)
AND (DO.OptionsID18 = '99' or DO.OptionsID18 is NULL)

-- ADD Products
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
			AND		DO.[OptionsID14] 	= car.[OptionsID]
			AND		DO.[ClassID]	= car.[ClassID]
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = ('ADD')
AND (DO.OptionsID14 = '1' OR DO.OptionsID16 = '1' OR DO.OptionsID18 = '1')

UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
			AND		DO.[OptionsID14] 	= car.[OptionsID]
			AND		DO.[ClassID]	= car.[ClassID]
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = ('ADD')
AND (DO.OptionsID14 = '99' AND DO.OptionsID16 = '99' AND DO.OptionsID18 = '99')

-- AAI Products
--40
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId = car.[ProductsID]
			AND		car.[OptionsID] 	= do.optionsid14
			AND     car.classid = do.classid
WHERE	mapJobsID = @intJobsID
AND DO.ProductsID = 'AAI'
AND (DO.OptionsID14 <> '99')

--42
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId 		= car.[ProductsID]
			AND		car.[OptionsID] 	= do.optionsid16 
			AND     car.classid = do.classid
WHERE	mapJobsID = @intJobsID
AND DO.ProductsID = 'AAI'
AND (DO.OptionsID16 <> '99')

--74
UPDATE DO
SET  Code = car.[FlexID]
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId 		= car.[ProductsID]
			AND		car.[OptionsID] 	= do.optionsid18
			AND     car.classid = do.classid
WHERE	mapJobsID = @intJobsID
AND DO.ProductsID = 'AAI'
AND (DO.OptionsID18 <> '99')

--All AAI opt outs
UPDATE DO
SET Code = car.FlexID
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN carICWP01FlexID AS car 
			ON 		DO.ProductsId 		= car.[ProductsID]
			AND		car.[OptionsID] 	= '99'
			and 		do.classid = car.classid
WHERE	mapJobsID = @intJobsID
AND DO.ProductsId = 'AAI'
AND DO.OptionsID14 ='99'
and  DO.OptionsID16 = '99'
and  DO.OptionsID18='99'

-- Update Product 13 to a different FlexID if Product 17 present for the same Person
UPDATE DO
SET Code = car.FlexID
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN DataOutICWP01Payroll AS DO1 	ON 	DO1.[mapJobsID] = DO.[mapJobsID]
				AND		DO1.[PersonsID] = DO.PersonsID
				AND		DO1.[ProductsID] = '17'
 				AND		DO1.[OptionsID] = '4'
 				AND		DO1.[Location] = DO.[Location]
 		INNER JOIN carICWP01FlexID AS car 
				ON 		car.[ProductsID] = '134'
				AND		DO.[OptionsID] 	= car.[OptionsID]
				AND		DO.[ClassID]	= car.[ClassID]
WHERE	DO.[mapJobsID] = @intJobsID
and DO.[ProductsID] = '13'
AND DO.[OptionsID] IN ('20','21','22','23','24')

UPDATE DO
SET Code = car.FlexID
FROM	DataOutICWP01Payroll AS DO 
		INNER JOIN DataOutICWP01Payroll AS DO1 	ON 	DO1.[mapJobsID] = DO.[mapJobsID]
				AND		DO1.[PersonsID] = DO.PersonsID
				AND		DO1.[ProductsID] = '17'
 				AND		DO1.[OptionsID] = '3'
 				AND		DO1.[Location] = DO.[Location]
 		INNER JOIN carICWP01FlexID AS car 
				ON 		car.[ProductsID] = '133'
				AND		DO.[OptionsID] 	= car.[OptionsID]
				AND		DO.[ClassID]	= car.[ClassID]
WHERE	DO.[mapJobsID] = @intJobsID
and DO.[ProductsID] = '13'
AND DO.[OptionsID] IN ('12','13','14','15','16')


-- CoverageLevel
UPDATE	DO
SET		[CoverageLevel] =
			CASE
				WHEN [ProductsID] IN ('1', '2') THEN
					CASE
						--	TNB 20051220 CODECHANGE
						WHEN [OptionsID] NOT IN ('99') THEN
							CASE
								WHEN [eeCoverageLevelsID] = '1' 	THEN '15'
								WHEN [eeCoverageLevelsID] = '3' 	THEN '2'
								WHEN [eeCoverageLevelsID] = '9' 	THEN '6'
								WHEN [eeCoverageLevelsID] = '12'	THEN '3'
								WHEN [eeCoverageLevelsID] = '22'	THEN '7'
								WHEN [eeCoverageLevelsID] = '42' 	THEN '8'
								WHEN [eeCoverageLevelsID] = '43' 	THEN '4'
								WHEN [eeCoverageLevelsID] = '48' 	THEN '5'
								WHEN [eeCoverageLevelsID] = '49' 	THEN '9'
								-- TD #3355
								WHEN [eeCoverageLevelsID] = '35' 	THEN '8'
								WHEN [eeCoverageLevelsID] = '50' 	THEN '13'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN '10'
						ELSE 'XX'
					END
				WHEN [ProductsID] = '5' THEN
					CASE
						WHEN [OptionsID] IN ('3', '5', '6') THEN '0'
						
						ELSE Null
					END
				WHEN [ProductsID] = '6' THEN
					CASE
						WHEN [OptionsID] IN ('1','2') THEN '0'
						
						ELSE Null
					END
				WHEN [ProductsID] = '7' THEN
					CASE
						WHEN [OptionsID] IN ('1') THEN '15'
						WHEN [OptionsID] = '99' THEN '10'
						ELSE NULL
					END
				WHEN [ProductsID] = '8' THEN
					CASE
						WHEN [OptionsID] = '4' THEN '15'
						WHEN [OptionsID] = '3' THEN '8'
						WHEN [OptionsID] = '99' THEN '10'
						ELSE Null
					END
				WHEN [ProductsID] = '10' THEN
					CASE
						WHEN [OptionsID] = '1' THEN '11'
						WHEN [OptionsID] = '99' THEN '10'
						ELSE Null
					END
				WHEN [ProductsID] = '11' THEN
					CASE
						WHEN [OptionsID] = '1' THEN '7'
						WHEN [OptionsID] = '99' THEN '10'
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN Null
					/*
					CASE
						WHEN [OptionsID] IN ('1', '2', '3', '4') THEN 
							CASE
								WHEN CAST([DependentsCount] AS int) > 0 THEN '1'
								
								ELSE '0'
							END
						WHEN [OptionsID] = '5' THEN 
							CASE
								WHEN CAST([DependentsCount] AS int) > 0 THEN '150'
								
								ELSE '50'
							END
						ELSE Null
					END
					*/
				WHEN [ProductsID] IN ('ICW') THEN
					CASE
						WHEN [OptionsID14] IN ('3', '4') 	AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '15'
						WHEN [OptionsID14] IN ('3', '4') 	AND [OptionsID16] IN ('4', '5') AND [OptionsID18] = '99' 	THEN '2'
						WHEN [OptionsID14] IN ('3', '4') 	AND [OptionsID16] IN ('4', '5') AND [OptionsID18] = '2' 	THEN '8'
						WHEN [OptionsID14] IN ('3', '4') 	AND [OptionsID16] = '99'		AND [OptionsID18] = '2' 	THEN '6'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('4', '5') AND [OptionsID18] = '99' 	THEN '11'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('4', '5') AND [OptionsID18] = '2' 	THEN '12'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN Null
						ELSE Null
					END
				WHEN [ProductsID] IN ('AAI') THEN
					CASE
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '15'
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] IN ('99') 	AND [OptionsID18] IN ('10','15') 	THEN '2'
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] IN ('1') 		AND [OptionsID18] IN ('10','15') 	THEN '8'
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] IN ('1') 		AND [OptionsID18] IN ('99') 	THEN '6'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('99') 	AND [OptionsID18] IN ('10','15') 	THEN '11'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('1') 		AND [OptionsID18] IN ('10','15')  	THEN '12'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 			THEN Null
						ELSE Null
					END
				WHEN [ProductsID] IN ('ADD') THEN
					CASE
						WHEN [OptionsID14] IN ('1') 		AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '15'
						WHEN [OptionsID14] IN ('1')		 	AND [OptionsID16] IN ('1') 		AND [OptionsID18] = '99' 	THEN '2'
						WHEN [OptionsID14] IN ('1')		 	AND [OptionsID16] IN ('1') 		AND [OptionsID18] = '1' 	THEN '8'
						WHEN [OptionsID14] IN ('1')		 	AND [OptionsID16] IN ('99') 	AND [OptionsID18] = '1' 	THEN '6'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('1')	 	AND [OptionsID18] = '99' 	THEN '11'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('1')	 	AND [OptionsID18] = '1' 	THEN '12'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '10'
						ELSE Null
					END
				WHEN [ProductsID] = '19' THEN
					CASE
						WHEN [OptionsID] IN ('1') 	THEN '-1'
						ELSE Null
					END
				WHEN [ProductsID] = '20' THEN
					CASE
						WHEN [OptionsID] IN ('1') 	THEN '-1'
						ELSE Null
					END
				WHEN [ProductsID] = '30' THEN
					CASE
						WHEN [OptionsID] IN ('2') THEN '0'
						ELSE Null
					END
				ELSE NULL
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID


-- Basis
UPDATE	DO
SET		[Basis] =
			CASE
				WHEN [ProductsID] = '8' THEN
					CASE
						WHEN [OptionsID] IN ('3', '4') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN
					CASE
						WHEN [OptionsID] IN ('12','20') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '14' THEN
					CASE
						WHEN [OptionsID] IN ('3', '4') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '16' THEN
					CASE
						WHEN [OptionsID] IN ('4', '5') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '18' THEN
					CASE
						WHEN [OptionsID] = '2' THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] IN ('AAI','ICW', 'ADD') THEN [Volume]
				ELSE '0'
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS Null


CREATE TABLE #tmpBasis
(PersonsID int,
 TotalVolume float)
 
INSERT INTO #tmpBasis
SELECT
 DO.PersonsID,
 SUM(CAST(PC.[Volume] AS float))
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.mapJobsID = @intJobsID
AND     (
	  	 (PROD.[EmployerKey] = '14' AND OPT.[EmployerKey] IN ('3','4')) OR 
		 (PROD.[EmployerKey] = '16' AND OPT.[EmployerKey] IN ('4','5')) OR
		 (PROD.[EmployerKey] = '18' AND OPT.[EmployerKey] IN ('2'))
		)
AND		DO.ErrorFlag IS Null
GROUP BY DO.PersonsID

UPDATE	DO
SET		[Basis] = t.TotalVolume
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN #tmpBasis AS t ON 	
										t.[PersonsID] 		= 	DO.[PersonsID]
										AND DO.[ProductsID] in ('14','16','18')
WHERE	DO.mapJobsID = @intJobsID

DROP TABLE #tmpBasis


CREATE TABLE #tmp1Basis
(PersonsID int,
 TotalVolume float)
 
INSERT INTO #tmp1Basis
SELECT
 DO.PersonsID,
 SUM(CAST(PC.[Volume] AS float))
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.mapJobsID = @intJobsID
AND     (
			(PROD.[EmployerKey] = '40' AND OPT.[EmployerKey] IN ('1','2')) OR 
			(PROD.[EmployerKey] = '74' AND OPT.[EmployerKey] IN ('10','15')) OR 
			(PROD.[EmployerKey] = '42' AND OPT.[EmployerKey] IN ('1'))
		)
AND		DO.ErrorFlag IS Null
GROUP BY DO.PersonsID

UPDATE	DO
SET		[Basis] = t.TotalVolume
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN #tmp1Basis AS t ON 	
										t.[PersonsID] 		= 	DO.[PersonsID]
										AND DO.[ProductsID] in ('14','16','18')
WHERE	DO.mapJobsID = @intJobsID

DROP TABLE #tmp1Basis

CREATE TABLE #tmp2Basis
(PersonsID int,
 TotalVolume float)
 
INSERT INTO #tmp2Basis
SELECT
 DO.PersonsID,
 SUM(CAST(PC.[Volume] AS float))
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN PersonCoverage45 AS PC	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE	DO.mapJobsID = @intJobsID
AND     (
			(PROD.[EmployerKey] = '7' 	AND OPT.[EmployerKey] IN ('1')) OR 
			(PROD.[EmployerKey] = '10' 	AND OPT.[EmployerKey] IN ('1')) OR 
			(PROD.[EmployerKey] = '11' 	AND OPT.[EmployerKey] IN ('1'))
		)
AND		DO.ErrorFlag IS Null
GROUP BY DO.PersonsID

UPDATE	DO
SET		[Basis] = t.TotalVolume
FROM	DataOutICWP01Payroll AS DO
				INNER JOIN #tmp2Basis AS t ON 	
										t.[PersonsID] 		= 	DO.[PersonsID]
										AND DO.[ProductsID] in ('7','10','11')
WHERE	DO.mapJobsID = @intJobsID

DROP TABLE #tmp2Basis


/***********************************************************
		Add Negative Sign to CostPerPay for Flex products
***********************************************************/

UPDATE 	DO
SET 	[CostPerPay] = 
			CASE
				WHEN [ProductsID] = '8' THEN 
					CASE
						WHEN [OptionsID] IN ('3', '4') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN
					CASE
						WHEN [OptionsID] IN ('12','13','14','15','16','21','22','23','24') THEN CAST([CostPerPay] AS Float)
					END
				WHEN [ProductsID] = '14' THEN
					CASE
						WHEN [OptionsID] IN ('3', '4') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '16' THEN
					CASE
						WHEN [OptionsID] IN ('4', '5') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '18' THEN
					CASE
						WHEN [OptionsID] = '2' THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '40' THEN
					CASE
						WHEN [OptionsID] IN ('1','2') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '74' THEN
					CASE
						WHEN [OptionsID] IN ('10','15') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '42' THEN
					CASE
						WHEN [OptionsID] IN ('1') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '7' THEN
					CASE
						WHEN [OptionsID] IN ('1') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '10' THEN
					CASE
						WHEN [OptionsID] IN ('1') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
				WHEN [ProductsID] = '11' THEN
					CASE
						WHEN [OptionsID] IN ('1') THEN CAST([CostPerPay] AS Float)
						ELSE Null
					END
	--			ELSE '0'
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] NOT IN ('19', '20', 'AAI', 'ICW', 'ADD')
AND		ISNULL([CostPerPay], '0') != '0'
AND		CAST([CostPerPay] AS Float) > 0

UPDATE 	DO
SET 	[CostPerPay] = CAST([CostPerPay] AS Float)
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('AAI','ICW', 'ADD')
AND		ISNULL([CostPerPay], '0') != '0'
AND		CAST([CostPerPay] AS Float) > 0

UPDATE 	DO
SET 	[CostPerPay] = '-' + LTrim(RTrim([CostPerPay]))
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('19', '20')
AND		ISNULL([CostPerPay], '0') != '0'
AND		CAST([CostPerPay] AS Float) > 0


exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageBeginDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ProductPlanStartDate', 101


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause = 
												' 
												AND ISNULL(A.[ProductsID], '''') 	= 	ISNULL(B.[ProductsID], '''') 
												',
											@intAddBackTerm 	= 0,
											@intAddBackChange 	= 0

											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/


		/*********************************************
				Flex ID's are determined using both Class and Option, so a change to either of those fields could result in a 
				Flex ID change. 

				If the Flex ID is changed, there should be one record terming the old Flex ID, and one record making effective 
				the new Flex ID. 

				If the Option was changed, there should be a CoverageEndDate and a new CoverageBeginDate to pull from the system. 

				If it was only the Class that changed, and the Option remained the same, then the effective date should be first 
				of the month following the Class Change Date for the new Flex ID.  The termination date of the old Flex ID should
				be the end of the month of the Class Change Date. 

				Exception:  When the class change from an eligible class (1, 2, 4, 5, 6) to a non eligible class (3). 
				In this case you would send new records terminating the benefits only.

				If only the State changes then the effective date should be the first of the month following the 
				AddressChangeDate. The termination of the old record should be the New Effective Date - 1.
		*********************************************/
		INSERT	INTO DataOutICWP01Payroll(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				-- [RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[ProductsID],
				[OptionsID],
				[ClassID],
				[eeCoverageLevelsID],
				[Volume],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[State],
				[DependentsCount],
				[OptionsID14],
				[OptionsID16],
				[OptionsID18],
				[ProductPlanStartDate],
				[GoalAmount],
				[EmployeeSSN],
				[CoverageBeginDate],
				[CoverageEndDate],
				[Code],
				[CoverageLevel],
				[Basis],
				[CostAnnual],
				[CostPerPay],
				[EEBasis],
				[PreCalc],
				[EELASTNAME],
				[EEFIRSTNAME],
				[CoverageChangeDate],
				[ErrorFlag],
				[ActionFlag],
				[Location]
				)
				(
				SELECT 	DISTINCT
						ADO.[mapEmployersID],                                           	-- [mapEmployersID]
						ADO.[mapJobsID],                                                	-- [mapJobsID]
						 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
						--RecordID,                                                     -- [RecordID]
						ADO.[PersonsID],                                                    -- [PersonsID]
						ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
						ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
						ADO.[MapperID],                                                     -- [MapperID]
						ADO.[ProductsID],                                                   -- [ProductsID]
						ADO.[OptionsID],                                                    -- [OptionsID]
						ADO.[ClassID],                                                      -- [ClassID]
						ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						ADO.[Volume],                                                       -- [Volume]
						ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						ADO.[State],                                                        -- [State]
						ADO.[DependentsCount],                                              -- [DependentsCount]
						ADO.[OptionsID14],                                                  -- [OptionsID14]
						ADO.[OptionsID16],                                                  -- [OptionsID16]
						ADO.[OptionsID18],                                                  -- [OptionsID18]
						ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
						ADO.[GoalAmount],                                                   -- [GoalAmount]
						ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
						ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						CASE
							WHEN	ISNULL(ADO.[OptionsID], '')	!=	ISNULL(DO.[OptionsID], '') THEN 
										ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
							ELSE
								CASE
									WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
												[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
									ELSE	
										CASE
											WHEN	ISNULL(ADO.[State], '')	!=	ISNULL(DO.[State], '') THEN
														DATEADD(d, -1, dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate]))
											ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
										END
								END
						END,                                       						-- [CoverageEndDate]
						ADO.[Code],                                                         -- [Code]
						ADO.[CoverageLevel],                                                -- [CoverageLevel]
						ADO.[Basis],                                                        -- [Basis]
						ADO.[CostAnnual],                                                   -- [CostAnnual]
						ADO.[CostPerPay],                                                   -- [CostPerPay]
						ADO.[EEBasis],                                                      -- [EEBasis]
						ADO.[PreCalc],                                                      -- [PreCalc]
						ADO.[EELASTNAME],													-- [EELASTNAME],
						ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
						ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
						Null,                                                    			-- [ErrorFlag]
						'TC',                                                            	-- [ActionFlag]
						EL.[EmployerKey]
				FROM	DataOutICWP01Payroll AS DO
						INNER JOIN ArchiveDataOutICWP01Payroll 	AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 		= 	DO.[MapperID]
																		AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																		AND	(
																				ADO.[Code] 					!= 	DO.[Code] OR
																				ADO.[eeCoverageLevelsID] 	!= 	DO.[eeCoverageLevelsID]
																			)
						INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																		AND	P.[MapperID]		=	DO.[PersonsMapperID]
						INNER JOIN PersonCoverage45				AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
																		AND	PC.[EmployersID]	=	P.[EmployersID]
																		AND	PC.[PersonsID]		=	P.[PersonsID]
						INNER JOIN camProducts 					AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	DO.[ProductsID]
						INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]

				WHERE	DO.[mapJobsID] = @intJobsID
				AND		ISNULL(DO.[ProductsID], '') NOT IN ('2', '13', '14', '16', '18', 'AAI', 'ICW', 'ADD')
				)


		/*********************************************
				ProductID 2, OptionID 4,5,6,7,99 (used to be 1, 2 or 99)
				There should ONLY be a record sent for this product when the coverage level changes 
				(do not send a new record if the option id changes and there is no coverage level change). 
				There will be a termination record for the old coverage level and a new record for the new coverage level. 
				Since Option 99 has a coverage level of 0 or null, it can be treated like Option 1 and 2. 
		*********************************************/
		INSERT	INTO DataOutICWP01Payroll(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[ProductsID],
				[OptionsID],
				[ClassID],
				[eeCoverageLevelsID],
				[Volume],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[State],
				[DependentsCount],
				[OptionsID14],
				[OptionsID16],
				[OptionsID18],
				[ProductPlanStartDate],
				[GoalAmount],
				[EmployeeSSN],
				[CoverageBeginDate],
				[CoverageEndDate],
				[Code],
				[CoverageLevel],
				[Basis],
				[CostAnnual],
				[CostPerPay],
				[EEBasis],
				[PreCalc],
				[EELASTNAME],
				[EEFIRSTNAME],
				[CoverageChangeDate],
				[ErrorFlag],
				[ActionFlag],
				[Location]
				)
				(
				SELECT 	DISTINCT
						ADO.[mapEmployersID],                                           	-- [mapEmployersID]
						ADO.[mapJobsID],                                                	-- [mapJobsID]
						 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
						--RecordID,                                                     -- [RecordID]
						ADO.[PersonsID],                                                    -- [PersonsID]
						ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
						ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
						ADO.[MapperID],                                                     -- [MapperID]
						ADO.[ProductsID],                                                   -- [ProductsID]
						ADO.[OptionsID],                                                    -- [OptionsID]
						ADO.[ClassID],                                                      -- [ClassID]
						ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						ADO.[Volume],                                                       -- [Volume]
						ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						ADO.[PayPeriodCostPost],                                    -- [PayPeriodCostPost]
						ADO.[State],                                                        -- [State]
						ADO.[DependentsCount],                                              -- [DependentsCount]
						ADO.[OptionsID14],                                                  -- [OptionsID14]
						ADO.[OptionsID16],                                                  -- [OptionsID16]
						ADO.[OptionsID18],                                                  -- [OptionsID18]
						ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
						ADO.[GoalAmount],                                                   -- [GoalAmount]
						ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
						ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						CASE
							WHEN	ISNULL(ADO.[OptionsID], '')	!=	ISNULL(DO.[OptionsID], '') THEN 
										ISNULL(PC.[CoverageEndDate], DATEADD(d, -1, PC.[CoverageBeginDate]))
							ELSE
								CASE
									WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
												[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
									ELSE	
										CASE
											WHEN	ISNULL(ADO.[State], '')	!=	ISNULL(DO.[State], '') THEN
														DATEADD(d, -1, dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate]))
											ELSE	
												CASE
													WHEN	ISNULL(ADO.[CoverageLevel], '')	!=	ISNULL(DO.[CoverageLevel], '') THEN
																DATEADD(d, -1, DO.[CoverageChangeDate])
													ELSE DATEADD(d, -1, DO.[CoverageBeginDate])
												END
										END
								END
						END,                                       						-- [CoverageEndDate]
						ADO.[Code],                                                         -- [Code]
						ADO.[CoverageLevel],                                                -- [CoverageLevel]
						ADO.[Basis],                                                        -- [Basis]
						ADO.[CostAnnual],                                                   -- [CostAnnual]
						ADO.[CostPerPay],                                                   -- [CostPerPay]
						ADO.[EEBasis],                                                      -- [EEBasis]
						ADO.[PreCalc],                                                      -- [PreCalc]
						ADO.[EELASTNAME],													-- [EELASTNAME],
						ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
						ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
						Null,                                                    			-- [ErrorFlag]
						'TC',                                                            	-- [ActionFlag]
						EL.[EmployerKey]
				FROM	DataOutICWP01Payroll AS DO
						INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 		= 	DO.[MapperID]
																		AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																		AND	(
																					ADO.[Code] 			!= 	DO.[Code]
																				OR	ADO.[CoverageLevel] !=	DO.[CoverageLevel]
																			)
						INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																		AND	P.[MapperID]		=	DO.[PersonsMapperID]
						INNER JOIN PersonCoverage45				AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
																		AND	PC.[EmployersID]	=	P.[EmployersID]
																		AND	PC.[PersonsID]		=	P.[PersonsID]
						INNER JOIN camProducts 					AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
																		AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
																		AND	PROD.[EmployerKey]	=	DO.[ProductsID]
--
						INNER JOIN camOptions 					AS OPT	ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
																		AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
																		AND	OPT.[EmployerKey]	=	DO.[ProductsID]
						INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]

--
				WHERE	DO.[mapJobsID] = @intJobsID
				AND		ISNULL(DO.[ProductsID], '') = '2'
				)


		/*********************************************
				ProductID 13, OptionID 6, 7, 8, 9 or 10 – Automatic Benefit

				A termination record must be sent when the Flex ID changes because dependents are added or removed, 
				note: dependents are NOT linked to this product. The termination date should be set to file send date - 1. 
				The effective date should be set to the file send date.
		*********************************************/
		INSERT	INTO DataOutICWP01Payroll(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				-- [RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[ProductsID],
				[OptionsID],
				[ClassID],
				[eeCoverageLevelsID],
				[Volume],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[State],
				[DependentsCount],
				[OptionsID14],
				[OptionsID16],
				[OptionsID18],
				[ProductPlanStartDate],
				[GoalAmount],
				[EmployeeSSN],
				[CoverageBeginDate],
				[CoverageEndDate],
				[Code],
				[CoverageLevel],
				[Basis],
				[CostAnnual],
				[CostPerPay],
				[EEBasis],
				[PreCalc],
				[EELASTNAME],
				[EEFIRSTNAME],
				[CoverageChangeDate],
				[ErrorFlag],
				[ActionFlag],
				[Location]
				)
				(
				SELECT 	DISTINCT
						ADO.[mapEmployersID],                                           	-- [mapEmployersID]
						ADO.[mapJobsID],                                                	-- [mapJobsID]
						 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
						--RecordID,                                                     -- [RecordID]
						ADO.[PersonsID],                                                    -- [PersonsID]
						ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
						ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
						ADO.[MapperID],                                                     -- [MapperID]
						ADO.[ProductsID],                                                   -- [ProductsID]
						ADO.[OptionsID],                                                    -- [OptionsID]
						ADO.[ClassID],                                                      -- [ClassID]
						ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						ADO.[Volume],                                                       -- [Volume]
						ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						ADO.[State],                                                        -- [State]
						ADO.[DependentsCount],                                              -- [DependentsCount]
						ADO.[OptionsID14],                                                  -- [OptionsID14]
						ADO.[OptionsID16],                                                  -- [OptionsID16]
						ADO.[OptionsID18],                                                  -- [OptionsID18]
						ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
						ADO.[GoalAmount],                                                   -- [GoalAmount]
						ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
						ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						CASE
							WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
										[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
							WHEN	ISNULL(ADO.[DependentsCount], '')	!=	ISNULL(DO.[DependentsCount], '') THEN
										DATEADD(d, -1, GETDATE())
							ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
						END,                                       							-- [CoverageEndDate]
						ADO.[Code],                                                         -- [Code]
						ADO.[CoverageLevel],                                                -- [CoverageLevel]
						ADO.[Basis],                                                        -- [Basis]
						ADO.[CostAnnual],                                                   -- [CostAnnual]
						ADO.[CostPerPay],                                                   -- [CostPerPay]
						ADO.[EEBasis],                                                      -- [EEBasis]
						ADO.[PreCalc],                                                      -- [PreCalc]
						ADO.[EELASTNAME],													-- [EELASTNAME],
						ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
						ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
						Null,                                                    			-- [ErrorFlag]
						'TC',                                                            	-- [ActionFlag]
						EL.[EmployerKey]
				FROM	DataOutICWP01Payroll AS DO
						INNER JOIN ArchiveDataOutICWP01Payroll 	AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 		= 	DO.[MapperID]
																		AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																		AND	ADO.[Code] 			!= 	DO.[Code]
						INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																		AND	P.[MapperID]		=	DO.[PersonsMapperID]
						INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]

				WHERE	DO.[mapJobsID] = @intJobsID
				AND		ISNULL(DO.[ProductsID], '') = '13'
				)


		/*********************************************
				Volume Changes - When the total Volume changes on Flex ID 100440 (Supplement Life Product IDs 14, 16 and 18), 
				there should be a termination record sent for the old volume amount and the termination date should be 1 day 
				prior to begin date on the new record.

				Do not send product 6 (LTD) and 13 (Company Paid Life) if salary changed (detected by Volume change) and class 
				value remains within the same group (i.e. "Employee Site" (4, 5) or non "Employee Site" (1, 2, 6)).
		*********************************************/
		INSERT	INTO DataOutICWP01Payroll(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				--[RecordID],
				[PersonsID],
				[PersonsMapperID],
				[DependentsMapperID],
				[MapperID],
				[ProductsID],
				[OptionsID],
				[ClassID],
				[eeCoverageLevelsID],
				[Volume],
				[PayPeriodCostPre],
				[PayPeriodCostPost],
				[State],
				[DependentsCount],
				[OptionsID14],
				[OptionsID16],
				[OptionsID18],
				[ProductPlanStartDate],
				[GoalAmount],
				[EmployeeSSN],
				[CoverageBeginDate],
				[CoverageEndDate],
				[Code],
				[CoverageLevel],
				[Basis],
				[CostAnnual],
				[CostPerPay],
				[EEBasis],
				[PreCalc],
				[EELASTNAME],
				[EEFIRSTNAME],
				[CoverageChangeDate],
				[ErrorFlag],
				[ActionFlag],
				[Location]
				)
				(
				SELECT 	DISTINCT
						ADO.[mapEmployersID],                                           	-- [mapEmployersID]
						ADO.[mapJobsID],                                                	-- [mapJobsID]
						 DO.[mapFileLoadLogID],                                         	-- [mapFileLoadLogID]
						--RecordID,                                                     -- [RecordID]
						ADO.[PersonsID],                                                    -- [PersonsID]
						ADO.[PersonsMapperID],                                              -- [PersonsMapperID]
						ADO.[DependentsMapperID],                                           -- [DependentsMapperID]
						ADO.[MapperID],                                                     -- [MapperID]
						ADO.[ProductsID],                                                   -- [ProductsID]
						ADO.[OptionsID],                                                    -- [OptionsID]
						ADO.[ClassID],                                                      -- [ClassID]
						ADO.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
						ADO.[Volume],                                                       -- [Volume]
						ADO.[PayPeriodCostPre],                                             -- [PayPeriodCostPre]
						ADO.[PayPeriodCostPost],                                            -- [PayPeriodCostPost]
						ADO.[State],                                                        -- [State]
						ADO.[DependentsCount],                                              -- [DependentsCount]
						ADO.[OptionsID14],                                                  -- [OptionsID14]
						ADO.[OptionsID16],                                                  -- [OptionsID16]
						ADO.[OptionsID18],                                                  -- [OptionsID18]
						ADO.[ProductPlanStartDate],                                         -- [ProductPlanStartDate]
						ADO.[GoalAmount],                                                   -- [GoalAmount]
						ADO.[EmployeeSSN],                                                  -- [EmployeeSSN]
						ADO.[CoverageBeginDate],                                            -- [CoverageBeginDate]
						CASE
							WHEN	ISNULL(ADO.[ClassID], '')	!=	ISNULL(DO.[ClassID], '') THEN
										[dbo].[mapGetLastDayOfCurrentMonth](CAST(P.[ClassDate] AS datetime))
							ELSE	DATEADD(d, -1, DO.[CoverageBeginDate])
						END,                                       							-- [CoverageEndDate]
						ADO.[Code],                                                         -- [Code]
						ADO.[CoverageLevel],                                                -- [CoverageLevel]
						ADO.[Basis],                                                        -- [Basis]
						ADO.[CostAnnual],                                                   -- [CostAnnual]
						ADO.[CostPerPay],                                                   -- [CostPerPay]
						ADO.[EEBasis],                                                      -- [EEBasis]
						ADO.[PreCalc],                                                      -- [PreCalc]
						ADO.[EELASTNAME],													-- [EELASTNAME],
						ADO.[EEFIRSTNAME],													-- [EEFIRSTNAME],
						ADO.[CoverageChangeDate],											-- [CoverageChangeDate],
						Null,                                                    			-- [ErrorFlag]
						'TC',                                                            	-- [ActionFlag]
						EL.[EmployerKey]
				FROM	DataOutICWP01Payroll AS DO
						INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 		= 	DO.[MapperID]
																		AND ADO.[ProductsID] 	= 	DO.[ProductsID]
																		AND (
																					ADO.[Code] 	!= 	DO.[Code]
																				OR 	ADO.[Basis] != 	DO.[Basis]
																				--TD #3355
																				OR 	ADO.[CostPerPay] != DO.[CostPerPay]
																			)
						INNER JOIN Persons45					AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
																		AND	P.[MapperID]		=	DO.[PersonsMapperID]
						INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]
				WHERE	DO.[mapJobsID] = @intJobsID
--TD #2790
				AND		DO.[ProductsID] IN ('AAI','ICW','ADD', '8') --TD #3355
				)


		/*********************************************
				Details: Updating logic when Class changes but the options stay the same: If it was 
				only the Class that changed, and the Option remained the same, then the effective 
				date should be first of the month following the Class Change Date for the new Flex ID.
				The termination date of the old Flex ID should be the end of the month of the Class 
				Change Date. 
		*********************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] = [dbo].[mapGetFirstOfTheMonthFollowingDate](CAST(P.[ClassDate] AS datetime))
		FROM	DataOutICWP01Payroll DO
				INNER JOIN DataOutICWP01Payroll AS DOT	ON	DOT.[mapJobsID] 	= 	DO.[mapJobsID]
														AND	DOT.[MapperID] 		= 	DO.[MapperID]
														AND DOT.[ProductsID] 	= 	DO.[ProductsID]
														AND DOT.[Code] 			!=	DO.[Code]
														AND DOT.[ClassID] 		!=	DO.[ClassID]
														AND	ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
				INNER JOIN Persons45 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
														AND	P.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		/*********************************************
				If only the State changes then the effective date should be the first of the month following the 
				AddressChangeDate. 
				The termination of the old record should be the New Effective Date - 1.
		*********************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] = dbo.mapGetFirstOfTheMonthFollowingDate(P.[AddressChangeDate])
		FROM	DataOutICWP01Payroll DO
				INNER JOIN DataOutICWP01Payroll AS DOT	ON 	DOT.[mapJobsID] 	= 	DO.[mapJobsID]
														AND	DOT.[MapperID] 		= 	DO.[MapperID]
														AND DOT.[ProductsID] 	= 	DO.[ProductsID]
														AND DOT.[State] 		!= 	DO.[State]
														AND DOT.[Code] 			!= 	DO.[Code]
														AND	ISNULL(DOT.[ActionFlag], '') 	LIKE 'T%'
				INNER JOIN Persons45 as P				ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
														AND	P.[PersonsID] 		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		/*********************************************
				ProductID 13, OptionID 6, 7, 8, 9 or 10 – Automatic Benefit

				A termination record must be sent when the Flex ID changes because dependents are added or removed, 
				note: dependents are NOT linked to this product. The termination date should be set to file send date - 1. 
				The effective date should be set to the file send date.

				Product 13 should be reported only for New Hires or when there is a change from “With Dependents” to 
				“Without Dependents” and vice versa.
		*********************************************/
		UPDATE	DO
		SET		[CoverageBeginDate] = GETDATE()
		FROM	DataOutICWP01Payroll DO
				INNER JOIN DataOutICWP01Payroll AS DOT	ON 	DOT.[mapJobsID] 		= 	DO.[mapJobsID]
														AND	DOT.[MapperID] 			= 	DO.[MapperID]
														AND DOT.[ProductsID] 		= 	DO.[ProductsID]
														AND DOT.[Code] 				!= 	DO.[Code]
														AND	DOT.[DependentsCount]	!=	DO.[DependentsCount]
														AND	ISNULL(DOT.[ActionFlag], '') LIKE 'T%'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') NOT LIKE 'T%'
		AND		DO.[ProductsID] = '13'


		/*********************************************
				Per Regina 20040205
				"The ENDDATEEND field for termination record has to be greater or equal to the ENDATEBEG field"
		*********************************************/
		UPDATE	DO
		SET		[CoverageEndDate] = [CoverageBeginDate]
		FROM	DataOutICWP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL 
		AND 	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		AND		DATEDIFF(d, CAST([CoverageBeginDate] AS datetime), CAST([CoverageEndDate] AS datetime)) < 0


		/*********************************************
				Default Coverage End Date to today date if it is null
		*********************************************/
		UPDATE	DO
		SET		[CoverageEndDate] = GETDATE()
		FROM	DataOutICWP01Payroll AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ErrorFlag] IS NULL 
		AND		ISNULL([ActionFlag], '') LIKE 'T%'
		AND		[CoverageEndDate] IS NULL


		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWP01Payroll', 'CoverageBeginDate',	101
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWP01Payroll', 'CoverageEndDate',		101


		-- Terminated benefits will be included on this file once
		UPDATE	DO
		SET		[ErrorFlag] = 7
		FROM	DataOutICWP01Payroll DO
				INNER JOIN ArchiveDataOutICWP01Payroll ADO	ON 	ADO.mapJobsID 			= 	DO.mapJobsID
															AND ADO.PersonsMapperID 	= 	DO.PersonsMapperID
															AND ADO.ProductsID 			= 	DO.ProductsID
															AND	ADO.[CoverageEndDate] 	IS 	NOT NULL
															AND	CAST(ISNULL(ADO.[CoverageEndDate], '') AS datetime) = CAST(ISNULL(DO.[CoverageEndDate], '') AS datetime)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[CoverageEndDate] IS NOT NULL


		/*********************************************
				No termination records are to be sent when the employee terminates employment
		*********************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 8
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN Persons45 AS P	ON 	P.[MapperID] 		= 	DO.[MapperID]
											AND	P.[TerminationDate] IS 	NOT NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND 	ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		/************************************************************
				Err records that have ProductsID = 14, 16, or 18
		************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 9
		FROM	DataOutICWP01Payroll AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProductsID] IN ('14', '16', '18')
		AND		DO.[ErrorFlag] IS NULL


		/************************************************************
				TD #4148
				But on the ISD it states: 
				Records for STD and LTD should only be sent on initial enrollments or when the 
				product terms due to benefits ineligibility.

				ProductID 5 (STD, Option 1) & ProductID 6 (LTD) – Automatic Benefit

				Product 5 Option 2 (CA STD) should never be sent. 

				Records for STD and LTD should only be sent on initial enrollments only or when the product terms due to benefits ineligibility or when the Flex ID changes.  Do not send when salary changes and recalculations are performed.
		************************************************************/
		/************************************************************
				Product 5 Option 2 (CA STD) should never be sent. 
		************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 10
		FROM	DataOutICWP01Payroll AS DO
		WHERE	mapJobsID = @intJobsID
		AND		[ProductsID] = '5'
		AND		[OptionsID] = '2'
		AND		[ErrorFlag] IS NULL


		/************************************************************
				Records for STD and LTD should only be sent on initial enrollments only or when the product terms due to benefits 
				ineligibility or when the Flex ID changes. 

				Do not send when salary changes and recalculations are performed.
		************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 11
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																AND	ADO.[MapperID]		=	DO.[MapperID]
																AND	ADO.[ProductsID]	=	DO.[ProductsID]
																AND	ADO.[Code]			=	DO.[Code]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'C'
		AND		DO.[ProductsID] IN ('5', '6')
		AND		DO.[CoverageEndDate] IS NULL


		/************************************************************
				ProductID 2, OptionID 1, 2 or 99
				do not send a new record if the option id changes and there is no coverage level change
		************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 12
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
																AND	ADO.[MapperID]				=	DO.[MapperID]
																AND	ADO.[ProductsID]			=	DO.[ProductsID]
																AND	ADO.[OptionsID]				!=	DO.[OptionsID]
																AND	ADO.[eeCoverageLevelsID]	=	DO.[eeCoverageLevelsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'C'
		AND		DO.[ProductsID] = '2'
		AND		DO.[CoverageEndDate] IS NULL


		/************************************************************
				Term record won't have name information
				We will use the name from the current record
		************************************************************/
		UPDATE	DO
		SET 	[EELASTNAME] = DON.[EELASTNAME],
				[EEFIRSTNAME] = DON.[EEFIRSTNAME]
		FROM 	[DataOutICWP01Payroll] AS DO
				INNER JOIN [DataOutICWP01Payroll] AS DON 	ON 	DON.[mapJobsID] 	= 	DO.[mapJobsID]
															AND DON.[PersonsID] 	= 	DO.[PersonsID]
															AND DON.[ProductsID] 	= 	DO.[ProductsID]
															AND DON.[EELASTNAME] 	IS 	NOT NULL
		WHERE 	DO.[mapJobsID] = @intJobsID
		AND		DO.[EELASTNAME] IS NULL
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] IS NOT NULL


		/************************************************************
				Do not send product 6 (LTD) and 13 (Company Paid Life) if salary changed (detected by Volume change) and class 
				value remains within the same group (i.e. "Employee Site" (4, 5) or non "Employee Site" (1, 2, 6)).
		************************************************************/
		--	Richard W Collins	11/29/04
		-- 	Error Out any Product 13 records which appear due to a change in Salary (Volume)
		--	Per TD #2277
		--
		-- 	The following code will err out any record with
		--		product 6, 13
		--		Salary change (this is reflect in Volume change)
		--		classid does not change
		--			from '1','2','3','6' 	to 	'1','2','3','6'
		--			or 
		--			from '4', '5'			to	'4', '5'
		/* Nathan Johnson 12/21/2004 : added product 6 (LTD) to this exclusion per TD #2649 */
		UPDATE	DataOutICWP01Payroll
		SET		[ErrorFlag] = 13
		FROM  	DataOutICWP01Payroll   DO 
				INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	DO.[MapperID] 	 	=	ADO.[MapperID] 
																AND DO.[mapJobsID]   	= 	ADO.[mapJobsID] 
																AND DO.[ProductsID]		=  	ADO.[ProductsID] 
																AND DO.[Volume]  		!= 	ADO.[Volume] 
		WHERE  	DO.[mapJobsID] = @intJobsID 
		AND  	DO.[ErrorFlag] IS NULL 
		AND  	DO.[ProductsID] IN ('6', '13')
		AND		(
						(
							DO.[ClassID] 	in ('1','2','3','6')
						AND	ADO.[ClassID] 	in ('1','2','3','6')
						)
					OR
						(
						DO.[ClassID] 		in ('4','5')
						AND	ADO.[ClassID] 	in ('4','5')
						)
				)


		/**********************************************************************************************	
				Connie Chang <cchang>, 7/11/2005: 
				I talked to Carley - if the effective date changes, then she does want a record to be 
				sent even if the Flex ID does not change.

				How about this logic if the changed record has a different effective date than in the 
				Archives and the event id = 29 and the event date is within the last 14 days - then 
				include on the file?
		**********************************************************************************************/
		UPDATE	DO
		SET		[ActionFlag] = 
					CASE
						WHEN PC.[eeEventID] = 29 AND DATEDIFF(d, PC.[EventDate], GETDATE()) <= 14 THEN DO.[ActionFlag]
						ELSE NULL
					END
		FROM  	DataOutICWP01Payroll   DO 
				INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	ADO.[mapJobsID]   			= 	DO.[mapJobsID] 
																AND	ADO.[MapperID] 	 			=	DO.[MapperID] 
																AND ADO.[ProductsID]			=  	DO.[ProductsID] 
																AND	ADO.[Code] 					= 	DO.[Code]
																--TD #2790
																AND	ISNULL(ADO.[eeCoverageLevelsID],'') 	= 	ISNULL(DO.[eeCoverageLevelsID],'')
																AND	ISNULL(ADO.[Basis],'')		= 	ISNULL(DO.[Basis],'')
																AND	ISNULL(ADO.[CostAnnual],'')	= 	ISNULL(DO.[CostAnnual],'')
																AND	ISNULL(ADO.[CostPerPay],'') = 	ISNULL(DO.[CostPerPay],'')
																AND	ISNULL(ADO.[EEBasis],'')	= 	ISNULL(DO.[EEBasis],'')
																AND	ISNULL(ADO.[PreCalc],'') 	= 	ISNULL(DO.[PreCalc],'')
																AND ISNULL(ADO.[CoverageBeginDate],'')  	!= 	ISNULL(DO.[CoverageBeginDate],'')
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID]				= 	DO.[mapJobsID]
																AND	PC.[PersonsID]				= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
																AND	CAST(PROD.[EmployerKey] AS int) IN (1, 2, 5, 6, 8, 13, 19, 20, 30)
		WHERE  	DO.[mapJobsID] = @intJobsID 
		AND  	DO.[ErrorFlag] IS NULL 
		AND  	ISNULL(DO.[ActionFlag], '') = 'C'
		AND		DO.[ProductsID] NOT IN ('14', '16', '18', 'AAI','ICW')


		UPDATE	DO
		SET		[ActionFlag] = 
					CASE
						WHEN PC.[eeEventID] = 29 AND DATEDIFF(d, PC.[EventDate], GETDATE()) <= 14 THEN DO.[ActionFlag]
						ELSE NULL
					END
		FROM  	DataOutICWP01Payroll   DO 
				INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO	ON	ADO.[mapJobsID]   			= 	DO.[mapJobsID] 
																AND	ADO.[MapperID] 	 			=	DO.[MapperID] 
																AND ADO.[ProductsID]			=  	DO.[ProductsID] 
																AND	ADO.[Code] 					= 	DO.[Code]
																-- TD #2790
																AND	ISNULL(ADO.[eeCoverageLevelsID],'') 	= 	ISNULL(DO.[eeCoverageLevelsID],'')
																AND	ISNULL(ADO.[Basis],'')		= 	ISNULL(DO.[Basis],'')
																AND	ISNULL(ADO.[CostAnnual],'')	= 	ISNULL(DO.[CostAnnual],'')
																AND	ISNULL(ADO.[CostPerPay],'') = 	ISNULL(DO.[CostPerPay],'')
																AND	ISNULL(ADO.[EEBasis],'')	= 	ISNULL(DO.[EEBasis],'')
																AND	ISNULL(ADO.[PreCalc],'') 	= 	ISNULL(DO.[PreCalc],'')
																AND ISNULL(ADO.[CoverageBeginDate],'')  	!= 	ISNULL(DO.[CoverageBeginDate],'')
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID]				= 	DO.[mapJobsID]
																AND	PC.[PersonsID]				= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD					ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
																AND	CAST(PROD.[EmployerKey] AS int) IN (14, 16, 18, 40, 42, 74)
		WHERE  	DO.[mapJobsID] = @intJobsID 
		AND  	DO.[ErrorFlag] IS NULL 
		AND  	ISNULL(DO.[ActionFlag], '') = 'C'
		AND		DO.[ProductsID] IN ('AAI','ICW')


		/**********************************************************************************************	
				Per td #4675
		**********************************************************************************************/
		UPDATE	DO
		SET		[ActionFlag] = NULL
		FROM	DataOutICWP01Payroll AS DO
				INNER JOIN ArchiveDataOutICWP01Payroll AS ADO	ON	ADO.[mapJobsID] 						= 	DO.[mapJobsID]
																AND	ADO.[MapperID]							=	DO.[MapperID]
																AND ISNULL(ADO.[ProductsID], '') 			= 	ISNULL(DO.[ProductsID], '') 
																AND ISNULL(ADO.[OptionsID], '') 			= 	ISNULL(DO.[OptionsID], '') 
																AND ISNULL(ADO.[EmployeeSSN], '') 			= 	ISNULL(DO.[EmployeeSSN], '') 
																AND ISNULL(ADO.[CoverageBeginDate], '') 	= 	ISNULL(DO.[CoverageBeginDate], '') 
																AND ISNULL(ADO.[CoverageEndDate], '') 		= 	ISNULL(DO.[CoverageEndDate], '') 
																AND ISNULL(ADO.[Code], '') 					= 	ISNULL(DO.[Code], '') 
																-- TD #2790
																AND ISNULL(ADO.[eeCoverageLevelsID], '') 	= 	ISNULL(DO.[eeCoverageLevelsID], '') 
																AND ISNULL(ADO.[Basis], '') 				= 	ISNULL(DO.[Basis], '') 
																AND ISNULL(ADO.[CostAnnual], '') 			= 	ISNULL(DO.[CostAnnual], '') 
																AND ISNULL(ADO.[CostPerPay], '') 			= 	ISNULL(DO.[CostPerPay], '') 
																AND ISNULL(ADO.[EEBasis], '') 				= 	ISNULL(DO.[EEBasis], '') 
																AND ISNULL(ADO.[PreCalc], '') 				= 	ISNULL(DO.[PreCalc], '') 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'C'


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/
/*************************************************************************
HEADER / TRAILER
*************************************************************************/




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
