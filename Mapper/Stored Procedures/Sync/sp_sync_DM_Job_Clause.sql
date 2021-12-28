CREATE PROCEDURE stage.sp_sync_DM_Job_Clause
        (  
        @intJobsID  as int  
        )


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   JobID
		
Returns :   None

Authors	:	Sean Macklin 27-Oct-2015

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


/******************************
Show the Tables with the TableName of the MapTable
******************************/

SELECT	*
FROM	mapDMClause DM
Where mapDMClauseID In (Select mapDMFromClauseID From mapDMTableClause Where mapJobsId = @intJobsID)
	or mapDMClauseID In (Select mapDMWhereClauseID From mapDMTableClause Where mapJobsId = @intJobsID)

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
