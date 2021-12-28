CREATE PROCEDURE [stage].[sp_get_Email_Attachments]
	(
		@intmapJobsId as int,
		@intmapJobsEmailRequestsID as int
	)

AS

/******************************************************************
Purpose :	This Proc will get Email Attachments

Inputs  :   mapJobsEmailRequestsID		-	intmapJobsEmailRequestsID
		
Returns :   None

Authors	:	Sean Macklin	08-Nov-2010

History:	
Notes:		

Sample:

exec 	sp_get_Email_Body_Text	360, 2, 1
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON

Select FullFileName
From mapJobsEmailAttachment
Where	mapJobsId = @intmapJobsId
	and mapJobsEmailRequestsID = @intmapJobsEmailRequestsID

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
			WHEN 1 THEN 'Error There was an error retrieving attachment names.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
EXEC dba.StageToDBO
GO