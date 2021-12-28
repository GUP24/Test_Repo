CREATE PROCEDURE Stage.sp_834_AddJobSegments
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
	FROM	mapJobsSegment
	WHERE	mapJobsID = @intJobsID


INSERT INTO mapJobsSegment
		(
		mapJobsID, 
		mapSegmentID, 
		ActiveSegment
		) 
SELECT	
		@intJobsID,
		L.mapSegmentID,
		1
FROM	mapSegment L
		INNER JOIN map834StandardSegment S ON L.mapSegmentID = S.mapSegmentID
		LEFT JOIN mapJobsSegment JS ON JS.mapJobsID = @intJobsID
								AND JS.mapSegmentID = L.mapSegmentID
WHERE	S.map834StandardID = 1
AND		JS.mapJobsID IS NULL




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