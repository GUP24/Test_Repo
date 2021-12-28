CREATE PROCEDURE stage.sp_FC_ANSI_GetActiveLoops
								(
								@intJobsID 			as int,
								@intParentLoopID	as int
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


/********************
ParentLoop = -1 is the first one
**********************/
IF @intParentLoopID = -1
	BEGIN
	
		SELECT 	L.[mapLoopID], 
				L.[LoopNumber], 
				L.[LoopName], 
				L.[ParentLoopID], 
				L.[MaxRepeat], 
				L.[ProcessOrder]
		FROM	mapLoop L
				INNER JOIN mapJobsLoop JL ON L.mapLoopID = JL.mapLoopID
		WHERE	JL.mapJobsID = @intJobsID
		AND		JL.ActiveLoop = 1
		AND		L.ParentLoopID IS NULL
		ORDER BY ProcessOrder
	
	END
ELSE
	BEGIN
	
		SELECT 	L.[mapLoopID], 
				L.[LoopNumber], 
				L.[LoopName], 
				L.[ParentLoopID], 
				L.[MaxRepeat], 
				L.[ProcessOrder]
		FROM	mapLoop L
				INNER JOIN mapJobsLoop JL ON L.mapLoopID = JL.mapLoopID
		WHERE	JL.mapJobsID = @intJobsID
		AND		JL.ActiveLoop = 1
		AND		L.ParentLoopID = @intParentLoopID
		ORDER BY ProcessOrder
		
	END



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
