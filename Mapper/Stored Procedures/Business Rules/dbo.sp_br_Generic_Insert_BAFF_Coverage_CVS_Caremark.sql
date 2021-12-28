--EXEC DBA.StageToDBO


CREATE PROCEDURE [STAGE].[sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark] 
	(
           @intEmployersID		int,
           @intJobsID 			int,  
           @intLoadLogID		int,
           @varProductBAFFCode	varchar(10),
           @intPrintSQLOnly		int = 0
        )  
        

/******************************************************************
Purpose :	This Proc will load Generic Coverage records for CVS-Caremark
			into the BAFFInEmployeeCoverage table
			

Inputs  :   JobID -- JobsID
					
Returns :   RuleName - Name of rule to apply (if any)

Authors	:	Richard W Collins		03/19/2009	TD#3421 (BAEDI)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID			int
DECLARE @intJobsID				int
DECLARE	@intLoadLogID			int
DECLARE	@varProductBAFFCode		varchar(10)
DECLARE @intPrintSQLOnly		int

SET		@intEmployersID			=	131	
SET 	@intJobsID				= 	1300
SET		@intLoadLogID			=	-1
SET 	@varProductBAFFCode		= 	'14'
SET		@intPrintSQLOnly		=	1

EXEC 	[dbo].[sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark]		@intEmployersID, 
																	@intJobsID,
																	@intLoadLogID,
																	@varProductBAFFCode,
																	@intPrintSQLOnly
											
						
*******************************************************************/ 
  
AS  
  
  
 
SET NOCOUNT ON  


DECLARE @varSQL as varchar(8000)
DECLARE @varProductID as varchar(8000)
DECLARE @varOptionID as varchar(8000)
DECLARE @varCoverageLevelsID as varchar(8000)
DECLARE @varVolume as varchar(8000)
DECLARE @varWHERE as varchar(8000)


IF(@varProductBAFFCode = '14')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = 'C1.[Sup_Sal_Mult]'
	SET @varVolume = 'C1.[Sup_Vol]'
	SET @varCoverageLevelsID = '''11'''
	SET @varWHERE = '
	AND		ISNULL(C1.[Sup_Sal_Mult],'''') IN (''1'',''2'',''3'',''4'',''5'',''6'',''7'',''8'')
	AND		ISNULL(C1.[Sup_Cov_End_Dt],''00/00/0000'') = ''00/00/0000''
	'
	
	GOTO SetSQL
END

IF(@varProductBAFFCode = '16')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = 'CASE WHEN C1.[EmployeeSmoker] = ''Y'' THEN ''2'' ELSE ''1'' END'
	SET @varVolume = 'C1.[Sup_Sp_Vol]'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		CAST(C1.[Sup_Sp_Vol] as decimal(18,2)) > 0
	AND		ISNULL(C1.[Sup_Sp_Cov_End_Dt],''00/00/0000'') = ''00/00/0000''
	'
	
	GOTO SetSQL
END


IF(@varProductBAFFCode = '18')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '1'
	SET @varVolume = 'C1.[Sup_Ch_Vol]'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		CAST(C1.[Sup_Ch_Vol] as decimal(18,2)) > 0
	AND		ISNULL(C1.[Sup_Ch_Cov_End_Dt],''00/00/0000'') = ''00/00/0000''
	'
	
	GOTO SetSQL
END


IF(@varProductBAFFCode = '8')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = 'C1.[ADD_Sal_Mult]'
	SET @varVolume = 'C1.[ADD_Vol]'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		CAST(C1.[ADD_Vol] as decimal(18,2)) > 0
	AND		ISNULL(C1.[ADD_Cov_End_Dt],''00/00/0000'') = ''00/00/0000''
	'
	
	GOTO SetSQL
END


IF(@varProductBAFFCode = '5')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '5'   --'C2.[State_Worked]'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		(ISNULL(C2.[STD_Coverage_Begin_Dt_YMD],'''') != '''' OR ISNULL(C2.[STD_Coverage_Begin_Dt_2_YMD],'''') != '''')
	AND		EM.[ClassID] = ''2''
	'
	/*
	AND		( 
				( EM.[ClassID] = ''2'' )
					--OR
					--( 
					--	EM.[ClassID] IN (''1'',''5'') 
					--		AND 
					--	ISNULL(C2.[State_Worked],'''') IN (''NY'',''HI'')  			
					--)
			)
	'
	*/
	GOTO SetSQL
END


IF(@varProductBAFFCode = '6')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = 'C1.[FLSA]'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		ISNULL(C2.[LTD_Coverage_Begin_Dt_YMD],'''') != ''''
	'
	
	GOTO SetSQL
END

IF(@varProductBAFFCode = '7')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '1'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = ' '
	
	
	GOTO SetSQL
END

IF(@varProductBAFFCode = '13')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '1'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = ' '
	
	
	GOTO SetSQL
END


IF(@varProductBAFFCode = '70')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '1'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		ISNULL(C2.[STD_Coverage_Begin_Dt_2_YMD],'''') != ''''
	AND		ISNULL(C2.[STD_Coverage_Begin_Dt_YMD],'''')   = ''''
	AND		EM.[ClassID] IN (''1'',''5'') 
	'
	/*
	AND		ISNULL(C2.[State_Worked],'''') NOT IN (''NY'',''HI'')  			
	'
	*/
	GOTO SetSQL
END

IF(@varProductBAFFCode = '52')
BEGIN

	SET @varProductID = @varProductBAFFCode
	SET	@varOptionID = '1'
	SET @varVolume = '0.00'
	SET @varCoverageLevelsID = 'NULL'
	SET @varWHERE = '
	AND		ISNULL(C2.[STD_Coverage_Begin_Dt_2_YMD],'''')  = ''''
	AND		ISNULL(C2.[STD_Coverage_Begin_Dt_YMD],'''')  != ''''
	AND		EM.[ClassID] IN (''1'',''5'') 
	'
	/*
	AND		ISNULL(C2.[State_Worked],'''') NOT IN (''NY'',''HI'')  			
	'
	*/
	GOTO SetSQL
END

SetSQL:

SET @varSQL = '
INSERT INTO BAFFInEmployeeCoverage
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		RecordType,
		SSN,
		ProductsID,
		OptionsID,
		CoverageLevelsID,
		CoverageBeginDate,
		CoverageChangeDate,
		CoverageEndDate,
		EventDate,
		PayPeriodCost,
		GoalAmount,
		MonthlyCost,
		MonthlyPremium,
		Volume,
		ProductStartDate,
		CarrierStartDate,
		CoverageCostChangeDate,
		PayPeriodCostPosttax,
		MonthlyCostPosttax,
		TaxFlag,
		EstPCP1Patient,
		EstPCP2Patient

	)
	SELECT
	' + CAST(@intEmployersID as varchar) + ',
	' + CAST(@intJobsID as varchar) + ',
	' + CAST(@intLoadLogID as varchar) + ',
	''EC'',
	LEFT(C1.[SSN],3) + ''-'' + Substring(C1.[SSN],4,2) + ''-'' + RIGHT(C1.[SSN],4),
	' + @varProductID + ', 
	' + @varOptionID + ',	
	' + @varCoverageLevelsID + ',
	''04/01/2009'',
	''04/01/2009'',
	NULL,
	''04/01/2009'',
	''0.00'',
	''0.00'',
	''0.00'',
	''0.00'',
	' + @varVolume + ', 
	''04/01/2009'',
	''04/01/2009'',
	''04/01/2009'',
	''0.00'',
	''0.00'',
	''0'',
	''0'',
	''0''
	FROM	DataInCVSCaremarkLife C1
					INNER JOIN BAFFInEmployees EM
						ON	REPLACE(EM.[SSN],''-'','''') = C1.SSN
					LEFT JOIN DataInCVSCaremarkSTDLTD C2
						ON	C1.[mapJobsID] 	= 	C2.[mapJobsID]
						AND C1.[SSN]		=	C2.[Empl_SSN]
	WHERE	C1.[mapJobsID] = ' + CAST(@intJobsID as varchar) + ' ' + @varWHERE


IF(@intPrintSQLOnly = 1)
BEGIN
	PRINT  (@varSQL)
END
ELSE
BEGIN

	EXEC  (@varSQL)

	-- Mapping code for Product 14 OptionsID

	IF(@varProductBAFFCode = '14')
	BEGIN

		UPDATE	EC
		SET		CoverageLevelsID = '10'
		FROM	BAFFInEmployeeCoverage EC
				INNER JOIN DataInCVSCaremarkLife C1
					ON	REPLACE(EC.[SSN],'-','') = C1.SSN
		WHERE 	EC.mapJobsID = @intJobsID
		AND		EC.ProductsID = '14'		
		AND		ISNULL(C1.[EmployeeSmoker],'') = 'Y'


	END
	
	

	
	-- Mapping code for Product 8 OptionsID
/*
	IF(@varProductBAFFCode = '8')
	BEGIN

		UPDATE	EC
		SET		OptionsID = CAST(OptionsID as int) + 8
		FROM	BAFFInEmployeeCoverage EC
				INNER JOIN DataInCVSCaremarkLife C1
					ON	REPLACE(EC.[SSN],'-','') = C1.SSN
		WHERE 	EC.mapJobsID = @intJobsID
		AND		EC.ProductsID = '8'
		AND		ISNULL(C1.[EmployeeSmoker],'') = 'Y'


	END	
*/
	-- Mapping code for Product 5 OptionsID
/*
	IF(@varProductBAFFCode = '5')
	BEGIN

		UPDATE	EC
		SET		OptionsID = CASE
								WHEN EM.ClassID = '2' THEN '5'
								WHEN EM.ClassID != '2' AND EC.OptionsID = 'NY' THEN '1'
								WHEN EM.ClassID != '2' AND EC.OptionsID = 'HI' THEN '3'
							END
		FROM	BAFFInEmployeeCoverage EC
				INNER JOIN BAFFInEmployees EM
					ON EC.SSN = EM.SSN
		WHERE 	EC.mapJobsID = @intJobsID
		AND		EC.ProductsID = '5'
		


	END

*/
	IF(@varProductBAFFCode = '6')
	BEGIN

		UPDATE	EC
		SET		OptionsID = CASE
								WHEN EC.OptionsID = 'E' THEN '2'
								ELSE '1'
							END
		FROM	BAFFInEmployeeCoverage EC
		WHERE	mapJobsID = @intJobsID		
		AND 	EC.ProductsID = '6'

	END

END
--EXEC DBA.StageToDBO

