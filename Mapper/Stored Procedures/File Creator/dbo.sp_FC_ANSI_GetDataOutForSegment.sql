CREATE PROCEDURE stage.sp_FC_ANSI_GetDataOutForSegment
								(
								@intJobsID 			as int,
								@intSegmentID		as int,
								@numParentRecordID	numeric(18, 0) = -1
								)

AS


/******************************************************************
Purpose :	This Proc will get unique filenames that need to be archived

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		6/13/2002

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

DECLARE	@varTableName	varchar(255)
DECLARE	@varSQL			varchar(8000)

/*********************************
Get the TableName
*********************************/
SELECT	@varTableName = T.TableName
FROM	mapSegment S
		INNER JOIN mapTables T ON S.mapTablesID = T.mapTablesID
WHERE	S.mapSegmentID = @intSegmentID

/**********************************
Create the Query for the Table
**********************************/
SET	@varSQL =	'SELECT	*
				FROM	' + @varTableName + '
				WHERE	mapJobsID = ' + CAST(@intJobsID as varchar) + '
				AND		mapSegmentID = ' + CAST(@intSegmentID as varchar) + '
				AND		IncludeInFile = 1'

/*****************************************************************
See if we should just grab the records associated with the Parent
******************************************************************/
IF @numParentRecordID != -1
	BEGIN
	
		SET	@varSQL = @varSQL + ' AND ParentRecordID = ' + CAST(@numParentRecordID as varchar)
	
	END
	
/********************
Add the Ordering
********************/
SET	@varSQL = @varSQL + ' ORDER BY SubscriberMapperID, IsSubscriber DESC, ProcessOrder'


--Print (@varSQL)
EXEC (@varSQL)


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
			WHEN 1 THEN 'Error There was a Problem getting the FileName'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
