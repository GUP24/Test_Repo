/****** Object:  Stored Procedure dbo.sp_get_Employer_and_Job_Names    Script Date: 2002-05-22 11:23:19 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_Employer_and_Job_Names]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_Employer_and_Job_Names]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_Employer_and_Job_Names    Script Date: 2002-05-22 11:23:19 AM ******/
create procedure [dbo].[sp_get_Employer_and_Job_Names]	(@intmapEmployersID	AS int,
														@intmapJobsID		AS int)

as

BEGIN

/*
** PRODUCTION DATE:		
**
** CREATION DATE:			05/22/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				Retrieve the employer name and job name
**
** MODIFICATION HISTORY:	HTB		Created		20020522
**
*/

set nocount on

/*
DECLARE @varLSPrefix	varchar(500)
DECLARE @vcSQL			varchar(4000)


exec sp_Util_AddLinkedServer_WithReturn @intmapEmployersID,
										@intmapJobsID,
										@varLSPrefix OUTPUT

SET @vcSQL = 
	'SELECT	ce.Name, mj.JobName
	FROM	mapJobs AS mj
			INNER JOIN ' + @varLSPrefix + 'Employers AS ce 
				ON ce.EmployerKey = CAST(mj.mapEmployersID AS varchar)
	WHERE	mj.mapEmployersID = ' + CAST(@intmapEmployersID AS varchar) + '
	AND		mj.mapJobsID = ' + CAST(@intmapJobsID AS varchar)

--PRINT (@vcSQL)		
EXEC (@vcSQL)	
*/

SELECT	EmployerName as Name, mj.JobName
FROM	mapJobs AS mj
		INNER JOIN mapEmployers AS ce ON ce.mapEmployersID = mj.mapEmployersID
WHERE	mj.mapEmployersID = @intmapEmployersID
AND		mj.mapJobsID = @intmapJobsID

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
