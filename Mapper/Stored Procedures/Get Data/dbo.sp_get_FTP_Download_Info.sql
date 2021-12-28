CREATE PROCEDURE stage.sp_get_FTP_Download_Info
	(
		@iJobID 	as int
	)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   JobID
		
Returns :   None

Authors	:	Thuy Bui			06/19/2006

History:	Anthony Bowman		4/10/2009
			Modified to add RecordType code for CVS file formats.

Notes:		

Sample:

exec	sp_get_FTP_Download_Info	xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	
		f.[URL],
		f.[UserID],
		f.[Password],
		f.[Path],
		f.[GetFileName],
		l.[FileDirectory],
		l.[FileArchiveDirectory],
		l.[FileName],
		t.[RecordType]
		
FROM	mapFileLoadLocations AS l
		INNER JOIN mapJobsFTP AS f 	ON	f.[mapJobsID]		=	l.[mapJobsID]
									AND	f.[mapJobsFTPID]	=	l.[mapJobsFTPID]
		Left Outer JOIN mapRecordTypes AS t ON t.[mapRecordTypesID] = f.[mapRecordTypesID]
WHERE	l.[mapJobsID] = @iJobID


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
			WHEN 1 THEN 'Error There was a Problem getting FTP download information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
