SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_MigrationJobList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_MigrationJobList]
GO

CREATE Procedure stp_S_MigrationJobList	@EmployersID int

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure returns a list of Migration Jobs for the Config Migration pages.

	Modification Date	: 1/5/2005
	Modified By		: yogesh
	Description		: removed hard coded DB name from the sql statement.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @LogonID int
Declare @CNFFunctionalityID int
Set @LogonID = 1
Set @CNFFunctionalityID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(2500)
BEGIN
	Exec stp_S_CampusDatabaseName 1, @CampDBName Output


	Set @cmd = N' 	select	distinct Job.CNFSynchJobID, Job.CNFSynchScheduledDate, Job.CNFSynchStatus, UserInfo.CNFFirstName + '' ''+UserInfo.CNFLastName as UserName, Emp.[Name], UserInfo.CNFEmail
					from	CNF_SynchronizationJob Job left join CNF_Logon Logon on Job.AuditLogonID = Logon.CNFLogonID
					left join CNF_UserInfo UserInfo on Logon.CNFUserInfoID = UserInfo.CNFUserInfoID
					left join CNF_SynchronizationFeature Feature on Job.CNFSynchJobID = Feature.CNFSynchJobID
					left join '+ltrim(@CampDBName)+'.dbo.Employers Emp on Feature.CNFEmployersID = Emp.EmployersID
					where	feature.CNFEmployersID = '+ltrim(@EmployersID)

	exec sp_executesql @cmd					
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
