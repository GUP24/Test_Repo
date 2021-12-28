CREATE PROCEDURE [Stage].[sp_834_AddJobLoops]
								(
								@intEmployersID 		as int, 
								@intJobsID 				as int,
								@intClearPriorRecords 	as int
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



IF	@intClearPriorRecords = 1
	DELETE
	FROM	mapJobsLoop
	WHERE	mapJobsID = @intJobsID


INSERT INTO mapJobsLoop
		(
		mapJobsID, 
		mapLoopID, 
		ActiveLoop
		) 
SELECT	
		@intJobsID,
		L.mapLoopID,
		1
FROM	mapLoop L
		INNER JOIN map834StandardLoop S ON L.mapLoopID = S.mapLoopID
		LEFT JOIN mapJobsLoop JL ON JL.mapJobsID = @intJobsID
								AND JL.mapLoopID = L.mapLoopID
WHERE	S.map834StandardID = 1
AND		JL.mapJobsID IS NULL




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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
GO
Exec DBA.StageToDbo
GO