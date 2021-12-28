CREATE PROCEDURE [stage].[sp_get_SendFailureEmail]
(
	@intJobsID			AS INT,
	@bitSendEmail		AS BIT OUTPUT
)

AS


/******************************************************************
Purpose :	This Proc will return a bit value of 1 if there is an 
			eeEmailTypeID of 2 that is Active defined in mapJobsEmailTo

Inputs  :   
		
Returns :   None

Authors	:	Jeremy Gannaway		Created		12/26/2011

History:	Richard W Collins	Modified    06/10/2016
			QC #205125 - Added coding for EOI Email Subject Headers

			(eeEmailTypesID = 12)
			-- Note Known issue with Failure Emails sending duplicate success email
			moved forward working changes for all success emails since failure email 
			handling was not in the original requirements (M. Nicholas)



Notes:		

Sample:

DECLARE		@intJobsID			int
DECLARE		@bitSendEmail		bit

SET @intJobsID = 3910

EXEC sp_get_SendFailureEmail 	@intJobsID, @bitSendEmail OUTPUT

PRINT	(@bitSendEmail)


*******************************************************************/

--IF EXISTS (SELECT * FROM mapJobsEmailTo WHERE mapJobsId = @intJobsID AND eeEmailTypesId - 2 AND Active = 1)


-- QC #205125
IF EXISTS (SELECT * FROM mapJobsEmailTo WHERE mapJobsId = @intJobsID AND eeEmailTypesId in (2,12) AND Active = 1)
	SET @bitSendEmail = 1
ELSE
	SET @bitSendEmail = 0


RETURN
GO





EXEC dba.StageToDBO
GO


