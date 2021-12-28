CREATE PROCEDURE stage.sp_dp_DataMover_ConsolidationDate
								(
								@intEmployersID 		as int, 
								@intJobsID 				as int,
								@intCampusEmployersID	as int,
								@dteConsolidationDate	as datetime OUTPUT
								)

AS


/******************************************************************
Purpose :	This Procedure will determine the date for consolidation of coverage on Campus.

Inputs  :   EmployersID
			JobID
		
Returns :   ConsolidationDate

Authors	:	Richard W Collins			01/23/2006		Created

History:	Richard W Collins			06/27/2006		Modified
			Added parameter for CampusEmployerID for where clause
			in ConsolidatePayroll logic using camPayCycle and camPayCalendar 

Notes:		

Sample:

DECLARE 	@dteConsolidation 	as 	datetime

exec 		sp_dp_DataMover_ConsolidationDate	xx, xxx, @dteConsolidation
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varReturn		varchar(50)
DECLARE	@dteForSP 		datetime


/*							
DECLARE	@intEmployersID 		int,
		@intJobsID 				int,
		@dteConsolidation 		datetime

SELECT	@intEmployersID 		= xx,
		@intJobsID 				= xxx,
		
		
*/

--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT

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
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT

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
				EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePayroll', @varReturn OUTPUT

				IF	@varReturn IS NOT NULL
					BEGIN
						IF	ISNUMERIC(@varReturn) = 1 
							SELECT	TOP 1 @dteForSP = CAL.[PayrollSnapDate]
							FROM  	camPayCalendar AS CAL
							 		INNER JOIN camPayCycle CYC
							 			ON 	CYC.[PayCycleID] = CAL.[PayCycleID]
							WHERE 	CYC.[EmployerKey] = @varReturn
							AND		CYC.[EmployersID] = @intCampusEmployersID
							AND  	PayrollFeedDate <= GetDate()
							ORDER BY 
									PayrollFeedDate DESC

						ELSE
							BEGIN
								SET		@intError = 2
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					SET	@dteForSP = GetDate()
			END
	END


DECLARE	@varUpToDate	varchar(50)
--	See if we should consolidate up to a certain date.
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidateUpToDate', @varUpToDate 	OUTPUT

IF ISNULL(@varUpToDate,'') != ''
	BEGIN
		IF ISDATE(@varUpToDate) = 1
			SET @dteForSP = Cast(@varUpToDate as datetime)
		ELSE
			SET	@dteForSP = GetDate()
	END
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

-- Return the Date to Consolidate
SET	@dteConsolidationDate = @dteForSP

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error unable to set the date for consolidation'
			WHEN 2 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePlusMonth or Day'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
