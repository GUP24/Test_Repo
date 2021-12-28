CREATE PROCEDURE [dbo].[sp_sync_Job_Metrics]

AS


/******************************************************************
Purpose :	This proc will return information from the mapJobMetrics table

Inputs  :   none
		
Returns :   none

Authors	:	Bobby Viall		02/16/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	Parameter, PeriodEnding, Measurement, DataChangeDate, AuditLogonID
FROM	mapJobMetrics
ORDER BY PeriodEnding DESC, mapMetricID ASC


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
			WHEN 1 THEN 'Error: There was a problem returning data from mapJobMetrics'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
