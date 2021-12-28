CREATE PROCEDURE [stage].[sp_get_SendSuccessEmail]
(
	@intJobsID		    as int,
	@bitSendEmail		as bit OUTPUT
)

AS


/******************************************************************
Purpose :	This Proc will return a bit value of 1 if we want to send
			success email, otherwise a zero

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		03/02/2007

History:	Jeremy Gannaway			Modified	12/29/2011
			-Changed logic to look in the mapJobsEmailTo table to 
			 determine if we should send a success email
Notes:		Richard W Collins       Modified    06/05/2016
            QC #205125
            -- added type of email for ESO custom headers


Sample:

DECLARE		@intJobsID		int
DECLARE		@bitSendEmail		bit

SET @intJobsID = 980

EXEC sp_get_SendSuccessEmail 	@intJobsID, @bitSendEmail OUTPUT


PRINT	(@bitSendEmail)


*******************************************************************/

DECLARE @varSendEmail as varchar(255)

/********************************************
DECLARE		@intJobsID		int
DECLARE		@bitSendEmail		bit


SET @intJobsID = 980
*********************************************/

IF EXISTS (SELECT * FROM mapJobsEmailTo WHERE mapJobsId = @intJobsID AND eeEmailTypesId in (1,11) AND Active = 1)
BEGIN
   SET @bitSendEmail = 1
END
  ELSE
BEGIN
   SET @bitSendEmail = 0
END

	
RETURN

GO

Exec dba.StageToDBO

GO