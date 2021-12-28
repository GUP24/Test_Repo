USE [msdb]
GO
/****** Object:  StoredProcedure [dbo].[upMapperJob]    Script Date: 04/04/2008 10:36:02 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		<DKELLIS>
-- Create date: <03-12-2008>
-- Description:	<Special proc owned by DBAs to allow mapper users to execute mapper jobs>
-- Modified By:  <Anthony Bowman>
-- Modification: <Added Input variables that we need in Mapper to submit jobs>
-- =============================================
ALTER PROCEDURE [dbo].[upMapperJob]
	@Job varchar(128) = null,
	@mapDataMoverID varchar(100) = null,
	@mapFileLoadID varchar(100) = null,
	@mapJobsID varchar(100) = null,
	@JobSource varchar(8000) = null,
	@JobDestination varchar(8000) = null,
	@SqlInput varchar(8000) = null,
	@SSISLog varchar(500) = null,
	@SSISServer varchar(500) = null

WITH EXECUTE AS SELF
AS
BEGIN
	SET NOCOUNT ON

	declare @cmd2 varchar(8000)
	declare @base varchar(8000)
	declare @Input1 varchar(8000)
	declare @Input2 varchar(8000)
	declare @Input3 varchar(8000)
	declare @Input4 varchar(8000)
	declare @Input5 varchar(8000)
	declare @Input6 varchar(8000)
	declare @Input7 varchar(8000)

		--if (@JobSource = ' ')
		--	SET @JobSource = @JobDestination
		set @base = 'dtexec /DTS "\MSDB\Campus\'
		set @Input1 = '" /SERVER CHADSQLNNNH207 /MAXCONCURRENT " -1 " /CHECKPOINTING OFF  /REPORTING V /SET "\Package.Variables[User::varSQLCon1].Value";"\"' + @JobSource + '""'
		set @Input2 = '" /SET "\Package.Variables[User::varSQLCon2].Value";"\"' + @JobDestination + '""'
		set @Input3 = '" /SET "\Package.Variables[User::varSqlInput].Value";"\"' + @SqlInput + '""'
		set @Input4 = '" /SET "\Package.Variables[User::varMapDataMoverID].Value";"\"' + @mapDataMoverID + '""'
		set @Input5 = '" /SET "\Package.Variables[User::varMapFileLoadID].Value";"\"' + @mapFileLoadID + '""'
		set @Input6 = '" /SET "\Package.Variables[User::varMapJobsID].Value";"\"' + @mapJobsID + '""'
		set @Input7 = '" /SET "\Package.Variables[User::varSSISServer].Value";"\"' + @SSISServer + '""'
		set @cmd2 = @base + @job + @Input1 + @Input2 + @Input3 + @Input4 + @Input5 + @Input6 + @Input7
		select @cmd2
		print @cmd2
		exec master..xp_cmdshell @cmd2
END