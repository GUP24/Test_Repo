/*
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_Synch_GetJobs]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_Synch_GetJobs]
GO
*/

--	EXEC dba.StageToDBO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


CREATE PROCEDURE [stage].[stp_Synch_GetJobs]

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date		:  7/16/2004
	Created By		:  Steven Cudd
	Description		:  This proc get all jobs that are ready to run.

	Modification Date	:  3/25/2009
	Modified By		:  Bobby Viall
	Description		:  TD9789 - Added ss.CNFLogoPath SourceLogoPath & ds.CNFLogoPath DestinationLogoPath to first Select query

	Modification Date	:  6/02/2009
	Modified By		:  Bobby Viall
	Description		:  TD9595 - Added sss.CNFConfigDBName ConfigSourceDatabase, ds.CNFConfigDBName ConfigDestinationDatabase to first Select query
**/

	/*
	select		*
	from		CNF_SynchronizationJob
	where		CNFSynchStatus = 0 and CNFSynchScheduledDate <= getdate()
	order by	CNFSynchScheduledDate
	*/

	select		j.*, ss.CNFServerAddress SourceServer, ss.CNFDatabaseName SourceDatabase, 
				ds.CNFServerAddress DestinationServer, ds.CNFDatabaseName DestinationDatabase, 
				UserInfo.CNFEmail, ss.CNFLogoPath SourceLogoPath, ds.CNFLogoPath DestinationLogoPath,
				ss.CNFConfigDBName ConfigSourceDatabase, ds.CNFConfigDBName ConfigDestinationDatabase
	from		CNF_SynchronizationJob j
			inner join CNF_ServerInformation_SYS ss on j.CNFSourceServerID = ss.CNFServerInfoID
			inner join CNF_ServerInformation_SYS ds on j.CNFDestServerID = ds.CNFServerInfoID
			inner join CNF_UserInfo UserInfo on j.AuditLogonID = UserInfo.CNFUserInfoID
	where		CNFSynchStatus = 0 and CNFSynchScheduledDate <= getdate()
	order by	CNFSynchScheduledDate

	select		f.*, fs.CNFMigrationOrder
	from		CNF_SynchronizationFeature f inner join CNF_SynchronizationJob j on f.CNFSynchJobID = j.CNFSynchJobID
			inner join CNF_Features_Sys fs on f.CNFFeatureID = fs.CNFFeatureID
	where		j.CNFSynchStatus = 0 and j.CNFSynchScheduledDate <= getdate()
	order by	j.CNFSynchJobID, CNFSynchScheduledDate, CNFMigrationOrder

	select		tk.*
	from		CNF_SynchronizationTableKeys tk
			inner join CNF_SynchronizationFeature f on tk.CNFSynchFeatureID = f.CNFSynchFeatureID
			inner join CNF_SynchronizationJob j on f.CNFSynchJobID = j.CNFSynchJobID
	where		j.CNFSynchStatus = 0 and j.CNFSynchScheduledDate <= getdate()
	order by	j.CNFSynchJobID, CNFSynchScheduledDate


GO

