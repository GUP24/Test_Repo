CREATE PROCEDURE stage.sp_sync_DM_GetFieldsForJob
						(
						@intJobsID 		int,
						@intDMTableID	int
						)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History	:	Bobby Viall					03/22/2011
					Added logic to account for @intJobsID = -2
			
			Bobby Viall					04/27/2011
					Updated logic for @intJobsID = -2
			
			Bobby Viall					11/15/2011
					Updated logic for @intJobsID = -2 to look for all DataIO% tables

Notes	:		

Sample	:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF	@intJobsID = -1
	BEGIN
		IF	@intDMTableID	IN (SELECT	d.mapDMTableID
								FROM	mapTables t
								INNER JOIN mapDMTable d
									ON	t.mapTablesID	= d.mapTablesID
								WHERE	t.TableName		LIKE 'DataIO%'	)
			SET	@intJobsID	= -2
	END

/************************************************************
	Show the Tables with the TableName of the MapTable
************************************************************/
SELECT	*
FROM	mapDMField F
WHERE	mapJobsID		= @intJobsID
	AND	mapDMTableID	= @intDMTableID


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
