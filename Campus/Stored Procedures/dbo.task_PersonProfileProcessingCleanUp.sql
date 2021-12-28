CREATE PROCEDURE dbo.task_PersonProfileProcessingCleanUp
	@RetVal int = 0 Output
AS

/********************************************************************************
FOR:		Cleaning up processed records from the Person Profile Processing table
CAMPUS VERSION: [8.0]
DATE CREATED:	[3/04/2008]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON
delete from personprofileprocessing where processflag in (1,5)
