CREATE PROCEDURE [dbo].[sp_get_email_filelocation]
	(
		@intmapJobsId as int
	)

AS

/******************************************************************
Purpose :	This Proc will check the return the filename to substitute 
            for the <joblocation> element in email body

Inputs  :   mapJobsID = intmapJobsID
		
Returns :   None

Authors	:	Ben Knox	27-Sept-2011

History:	
Notes:		

Sample:
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON

  SELECT DISTINCT 
		RTrim (IsNull (FTP.URL,''))
		+ RTrim (IsNull (FTP.[Path],'')) 
		+ RTrim (IsNull (FTP.GetFileName,'')) as FileName 
      FROM mapJobsFTP FTP WHERE FTP.mapJobsID = @intmapJobsId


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

go
dba.stagetodbo
go
