CREATE PROCEDURE stage.sp_dp_ExecuteDataMoverScrubber
								(
									@intDataMoverID	as int,
									@intPrintSQLOnly as int = 0
								)

AS


/******************************************************************
Purpose :	This Procedure will execute dynamic SQL for all rows 
			in the mapDataMoverScrubber table for the specified mapDataMoverID
			
Inputs  :   @intDataMoverID - Data Mover ID
					
Returns :   

Authors	:	Richard W Collins		02/07/2008

History:	
			
Notes:		

Sample:


DECLARE 	@intDataMoverID		int
SET			@intDataMoverID		=	2

exec 		sp_dp_ExecuteDataMoverScrubber	@intDataMoverID, 1

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE @varSPName				varchar(500)


/*
DECLARE 	@intDataMoverID		int
DECLARE 	@intPrintSQLOnly	int

SET			@intDataMoverID		= 2
SET			@intPrintSQLOnly	= 1
	
*/

SET NOCOUNT ON

DECLARE @varSQL as varchar(7000)
DECLARE @intDataMoverScrubberID as int

DECLARE @intCount as int
DECLARE @intTotal as int

CREATE TABLE #tScrub
(
	RecordID int Identity(1,1),
	mapDataMoverScrubberID int
)

INSERT INTO #tScrub (mapDataMoverScrubberID)
SELECT 	mapDataMoverScrubberID
FROM	mapDataMoverScrubber
WHERE	mapDataMoverID = @intDataMoverID

SET @intCount = 0

SELECT @intTotal = count(*)
FROM #tScrub

WHILE(@intCount < @intTotal)
BEGIN

	SET @intCount = @intCount + 1
	
	SELECT @varSQL = ScrubSQL
	FROM	mapDataMoverScrubber s
			INNER JOIN #tScrub t
				ON t.mapDataMoverScrubberID = s.mapDataMoverScrubberID
	WHERE	t.RecordID = @intCount
	AND		s.Active = 1

	IF (@intPrintSQLOnly = 0)
		EXEC (@varSQL)  
	ELSE
		PRINT (@varSQL)
		

END

 
DROP TABLE #tScrub

SET NOCOUNT OFF


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem querying the mapDataMover table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
