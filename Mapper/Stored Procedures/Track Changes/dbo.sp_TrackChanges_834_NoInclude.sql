CREATE PROCEDURE stage.sp_TrackChanges_834_NoInclude
								(
								@intEmployersID		as int,
								@intJobsID 			as int,
								@intTestMode 		as int,
								@intFileLoadLogID	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varSQL			varchar(5000)

DECLARE Csr CURSOR FOR
SELECT	T.TableName, S.mapSegmentID
FROM   	mapJobsSegment JS 
		INNER JOIN mapSegment S
			ON JS.mapSegmentID = S.mapSegmentID
		INNER JOIN mapTables T
			ON S.mapTablesID = T.mapTablesID
WHERE   mapJobsID = @intJobsID
AND		JS.ActiveSegment = 1
AND		S.mapSegmentID NOT IN (62,64,1,2,3,4,5,6,7,8,61,65,63)

DECLARE
    @varTableName	varchar(255), @intSegmentID int
    

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @varTableName, @intSegmentID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    
    	SET	@varSQL = 'UPDATE	' + @varTableName + '
    					SET		IncludeInFile = 0
    					WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
    					AND		mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
    					AND		IncludeInFile = 1'
  		
  		--PRINT @varSQL
  		EXEC (@varSQL)

    END
    FETCH NEXT FROM Csr INTO @varTableName, @intSegmentID
    
END
CLOSE Csr
DEALLOCATE Csr



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
