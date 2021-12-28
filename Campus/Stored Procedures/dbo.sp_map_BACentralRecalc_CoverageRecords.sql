   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentralRecalc_CoverageRecords]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentralRecalc_CoverageRecords]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentralRecalc_CoverageRecords]
						(
						@intEmployersID				as int,
						@varCoverageTable			as varchar(50),
						@intProductsID 				as int,
						@intOptionsID 				as int,
						@inteeCoverageLevelsID		as int,
						@intEmployersLocationID		as int,
						@inteeClassID				as int,
						@intCoverageRecords			as int OUTPUT
						)


AS


/******************************************************************
Purpose :	This Proc will return the # of coverage records for the
			specified coverage table given several parameters for an employer
			
			1. ProductsID
			2. OptionsID
			3. CoverageLevelsID
			4. LocationID
			5. ClassID
			
			
			

Inputs  :   EmployersID,
			JobID
		
Returns :   	None

Authors	:	Richard W Collins		01/23/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @intEmployersID as int
DECLARE @varCoverageTable as varchar(200)
DECLARE @intProductsID as int
DECLARE @intOptionsID as int
DECLARE @inteeCoverageLevelsID as int
DECLARE @intEmployersLocationID as int
DECLARE @inteeClassID as int
DECLARE @intCoverageRecords as int

SET @varCoverageTable = 'PersonCoverage'
SET	@intEmployersID = 72
SET	@intProductsID = 0
SET	@intOptionsID = 0
SET @inteeCoverageLevelsID = 0
SET @intEmployersLocationID = 0
SET @inteeClassID = 0


EXEC 	sp_map_BACentralRecalc_CoverageRecords  @intEmployersID,
												@varCoverageTable,
												@intProductsID,
												@intOptionsID,
												@inteeCoverageLevelsID,
												@intEmployersLocationID,
												@inteeClassID,
												@intCoverageRecords OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)
/*
DECLARE @varCoverageTable as varchar(200)
DECLARE @intEmployersID as int
DECLARE @intProductsID as int
DECLARE @intOptionsID as int
DECLARE @inteeCoverageLevelsID as int
DECLARE @intEmployersLocationID as int
DECLARE @inteeClassID as int
DECLARE @intCoverageRecords as int

SET @varCoverageTable = 'PersonCoverage'
SET	@intEmployersID = 72
SET	@intProductsID = 0
SET	@intOptionsID = 0
SET @inteeCoverageLevelsID = 0
SET @intEmployersLocationID = 0
SET @inteeClassID = 0




*/


SET NOCOUNT ON

DECLARE @varOptionsTable as varchar(25)



CREATE TABLE #tmp
(
	TotalCount  int
)

IF(LEFT(@varCoverageTable,8) = 'NextYear')
BEGIN
	SET @varOptionsTable = 'NextYearOptions'
END
ELSE
BEGIN
	SET @varOptionsTable = 'Options'
END

SET @varSQL = 'INSERT INTO #tmp 
SELECT count(*) FROM ' + @varCoverageTable + ' PC 
INNER JOIN Persons P 
	ON P.[PersonsID] = PC.[PersonsID] 
INNER JOIN ' + @varOptionsTable + ' Opt
	ON Opt.[ProductsID] = PC.[ProductsID]
	AND Opt.[OptionsID] = PC.[OptionsID]
	AND Opt.OptOutFlag = 0
WHERE PC.EmployersID = ' + Cast(@intEmployersID as varchar) + '
AND (P.[TerminationDate] IS NULL OR P.[TerminationDate] > Getdate() )
'

IF(@intProductsID > 0)
BEGIN
	SET @varSQL = @varSQL + ' AND PC.ProductsID = ' + cast(@intProductsID as varchar)
END

IF(@intOptionsID > 0)
BEGIN
	SET @varSQL = @varSQL + ' AND PC.OptionsID = ' + cast(@intOptionsID as varchar)
END

IF(@inteeCoverageLevelsID > 0)
BEGIN
	SET @varSQL = @varSQL + ' AND PC.eeCoverageLevelsID = ' + cast(@inteeCoverageLevelsID as varchar)
END

IF(@intEmployersLocationID > 0)
BEGIN
	SET @varSQL = @varSQL + ' AND P.EmployersLocationID = ' + cast(@intEmployersLocationID as varchar)
END

IF(@inteeClassID > 0)
BEGIN
	SET @varSQL = @varSQL + ' AND P.eeClassID = ' + cast(@inteeClassID as varchar)
END


--PRINT @varSQL

EXEC (@varSQL)

SELECT @intCoverageRecords = TotalCount
from #tmp


DROP TABLE #tmp

SET NOCOUNT OFF





GO

