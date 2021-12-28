create procedure stage.sp_br_PayDed_Update_SendDate
		(
				@intEmployersID as int,
				@intJobsID 		as int,
				@intBillingDay	as int,
				@intTablesID	as int
		)

AS

/******************************************************************
Purpose :   This Proc will alter select data from the PayChex file
			
Inputs  :   EmployersID
			JobID
			TablesID
		
Returns :   None

Authors	:	Bobby Viall		02/29/2012	

History	:

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(800)
DECLARE	@varSPName		varchar(255)
DECLARE @varLogMsg		varchar(255)

DECLARE @dteBillDate	smalldatetime
DECLARE @dteSendDate	smalldatetime
DECLARE @varSendDate	varchar(10)
DECLARE @intDayOfWeek	int

SET NOCOUNT ON

SET	@varLogMsg = 'Purge DataOut tables.'



SET	@dteBillDate	= CAST(CAST(Month(DateAdd(m, 1, GETDATE())) AS varchar) + '/' 
					+ CAST(@intBillingDay AS varchar) + '/' 
					+ CAST(Year(DateAdd(m, 1, GETDATE())) AS varchar) AS smalldatetime)

SET	@intDayOfWeek	= DATEPART(dw, @dteBillDate)

IF(@intDayOfWeek IN (1,6,7))
	BEGIN
		SET	@dteSendDate	= CASE @intDayOfWeek
							WHEN 1 THEN DateAdd(d, 2, @dteBillDate)
							WHEN 6 THEN DateAdd(d, 3, @dteBillDate)
							WHEN 7 THEN DateAdd(d, 3, @dteBillDate)
						END							
	END
ELSE
	BEGIN
		SET	@dteSendDate	= DateAdd(d, 1,@dteBillDate)
	END


SET	@varSendDate	= CAST(Month(@dteSendDate) AS varchar) + '/' + CAST(Day(@dteSendDate) AS varchar) + '/' + CAST(Year(@dteSendDate) AS varchar)


IF NOT EXISTS(SELECT * FROM mapJobsSendDate WHERE TablesID = @intTablesID AND SendDate = @varSendDate)
	BEGIN
		INSERT INTO mapJobsSendDate
				(TablesID, SendDate, SendFlag)
		SELECT	@intTablesID, @varSendDate, 1
	END
	
	

SET NOCOUNT OFF

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
