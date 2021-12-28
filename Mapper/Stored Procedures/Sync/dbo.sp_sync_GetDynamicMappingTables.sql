CREATE PROCEDURE stage.sp_sync_GetDynamicMappingTables
								(
								@intJobsID 	as int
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

SET NOCOUNT ON 

/*******************************
Build the Table to hold the Data
*******************************/
CREATE TABLE #tmp
	(
		[mapDMTableID] [int],
		[mapTablesID] [int],
		[DMTableName] [varchar] (100) ,
		[mapJobsID] [int] ,
		[ProcessOrder] [int] ,
		[ProcessGroupID] [int] 
	)

/******************************
Insert the Data about the Dynamic Tables
******************************/
INSERT INTO #tmp
	(
		mapDMTableID,
		mapTablesID,
		DMTableName
	)
	(
	SELECT	mapDMTableID,
			mapTablesID,
			DMTableName
	FROM	mapDMTable
	)
	
/**********************************
Add the Information about the Job passed in
**********************************/
UPDATE	T
SET		mapJobsID = J.mapJobsID,
		ProcessOrder = J.ProcessOrder,
		ProcessGroupID = J.ProcessGroupID
FROM	#tmp T
		INNER JOIN mapJobsDMTable J ON T.mapDMTableID = J.mapDMTableID
WHERE	J.mapJobsID = @intJobsID


/*****************************
Select the data out of the Temp Table
*****************************/
SELECT	*
FROM	#tmp
ORDER BY
		mapJobsID DESC,
		ProcessGroupID ASC,
		ProcessOrder ASC
		
		
/*************************
Drop the Temp Table
*************************/
DROP TABLE #tmp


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
