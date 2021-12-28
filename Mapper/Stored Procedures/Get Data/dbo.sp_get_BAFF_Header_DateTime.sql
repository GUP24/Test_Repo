CREATE PROCEDURE stage.sp_get_BAFF_Header_DateTime
									(
									@varBAFFDateTime 	varchar(25) OUTPUT,
									@dteDefaultDate 	datetime = NULL
									)


AS


/******************************************************************
Purpose :	This Proc will get the current Date/Time in the BAFF
			Format without a space in the middle

Inputs  :   varBAFFDateTime
			dteDefaultDate
		
Returns :   None

Authors	:	Christopher Richards		6/7/2002

History:	

Notes:		

Sample:

DECLARE	@varBAFFDateTime	varchar(255)

exec 	sp_get_BAFF_Header_DateTime @varBAFFDateTime OUTPUT

SELECT	@varBAFFDateTime

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@dteDefaultTime	datetime


--Set the Default if it has not already been set
IF 	@dteDefaultDate IS NULL
	SET	@dteDefaultDate = GetDate()


SET	@varBAFFDateTime = CONVERT(varchar, @dteDefaultDate, 101) + 
						RIGHT('0' + CAST(datepart(hh, @dteDefaultDate) as varchar), 2) + ':' +
						RIGHT('0' + CAST(datepart(mi, @dteDefaultDate) as varchar), 2) + ':' +
						RIGHT('0' + CAST(datepart(ss, @dteDefaultDate) as varchar), 2)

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
			WHEN 1 THEN 'There was a Problem Converting the date from the specified value ' + CAST(@dteDefaultDate as varchar)
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
