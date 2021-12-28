create procedure stage.sp_UtilGetPendingDate
								(
								@intEmployersID		as int, 
								@intJobsID 			as int,
								@dteForSP			as datetime OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will Return the Date from the Job Registry
			Where it is specified to ConsolidatePendingPlusMonth / or Day
			
Inputs  :   EmployersID
			JobID
Outputs	:	@dteConsolidateDate	- This is the Date that is returned from the Job Registry
		
Returns :   0 - False - No Consolidate for Pending
			1 - True - Consolidate the Pending Table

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


DECLARE	@varReturn		varchar(50)
DECLARE	@varSQL			varchar(2000)
DECLARE	@varDirection	varchar(50)


--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePendingPlusMonth', @varReturn OUTPUT

IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(m,CAST(@varReturn as int),GetDate())
		ELSE
			BEGIN
				SET		@intError = 2
				GOTO 	ERRORHANDLER
			END
	END
ELSE
	BEGIN
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePendingPlusDay', @varReturn OUTPUT

		IF	@varReturn IS NOT NULL
			BEGIN
				IF	ISNUMERIC(@varReturn) = 1 
					SET	@dteForSP = DATEADD(d,CAST(@varReturn as int),GetDate())
				ELSE
					BEGIN
						SET		@intError = 2
						GOTO 	ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				--There is not Consolidate for the Pending Table
				SET	@dteForSP = GETDATE()
			END
	END


/***************************
See if we should do the Consolidate
***************************/
--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePending', @varReturn OUTPUT

IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			RETURN CAST(@varReturn as numeric)
		ELSE
			RETURN 0
	END
ELSE
	RETURN 0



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
