CREATE PROCEDURE stage.sp_util_UpdatePerfInfo
								(
								@intJobsID 			as int,
								@varProcessItem		as varchar(255),
								@dteStartDate		as datetime = NULL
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

DECLARE	@dteCurrentDate	datetime
DECLARE	@numTickCount	numeric(18)


SET	@dteCurrentDate = GetDate()

IF	@dteStartDate IS NOT NULL
	SET	@numTickCount = DATEDIFF(ms,@dteStartDate, @dteCurrentDate)
ELSE
	SET	@numTickCount = NULL

INSERT INTO	mapBusinessRulePerf
		(
		mapJobsID,
		ProcessText,
		StartDateTime,
		EndDateTime,
		TickCount
		)
VALUES
		(
		@intJobsID,
		@varProcessItem,
		@dteStartDate,
		@dteCurrentDate,
		@numTickCount
		)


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
