SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_GroupEmployerStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_GroupEmployerStatus]
GO

Create Procedure stp_M_GroupEmployerStatus
	@EmployersID int = NULL,
	@GroupEmployerID int,
	@PreviousGEID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/28/2002
	Created By		: yOGESH p
	Description		: This procedure ensures that in case there was only one client that was set as self as group and that group is now being used by some other client
		then the original client's GroupEmployerTypeFlag is set to 1, also if there are only two clients having the same groupemployerid and one of them changes the group , If 
		the GroupEmployerName and EmployerName of the other client is same then it's flag needs to be reset to 0

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

Declare @EmpID int
Declare @GEID int
Declare @GEName varchar(50)
Declare @Name varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)

	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1  = N''+' Select @EmpID = e.EmployersID,@GEID = e.GroupEmployerTypeFlag,@Name  = e.Name,@GEName = ge.GroupEmployerName
		from '+ltrim(@CampDBName)+'.dbo.Employers e INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge On e.GroupEmployerID = ge.GroupEmployerID and
		e.GroupEmployerID = '+ltrim(@GroupEmployerID)+'  and EmployersID ! = '+isnull(ltrim(str(@EmployersID)),0)+' and (Select count(*) from '+ltrim(@CamPDBName)+'.dbo.Employers Where GroupEmployerID  = ge.GroupEmployerID and EmployersID ! = '+isnull(ltrim(str(@EmployersID)),0)+' ) = 1
		and e.Name = ge.GroupEmployerName '+''
--	print @cmd1
	Set @paramdef = N''+' @EmpID int Output, @GEID int Output,@Name varchar(50) Output, @GEName varchar(50) Output '
	Exec sp_executesql @cmd1,@paramdef,@EmpID Output,@GEID Output,@Name Output, @GEName Output
--	Select @GEID
	--Select @EmpID
	
	If @GEID is NULL  and @EmpID is NULL
		BEGIN
			Set @cmd1  = N''+' Select @EmpID = e.EmployersID,@GEID = e.GroupEmployerTypeFlag,@Name  = e.Name,@GEName = ge.GroupEmployerName
				from '+ltrim(@CampDBName)+'.dbo.Employers e INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge On e.GroupEmployerID = ge.GroupEmployerID and
				e.GroupEmployerID = '+ltrim(@PreviousGEID)+'  and EmployersID ! = '+isnull(ltrim(str(@EmployersID)),0)+' and (Select count(*) from '+ltrim(@CamPDBName)+'.dbo.Employers Where GroupEmployerID  = ge.GroupEmployerID and EmployersID ! = '+isnull(ltrim(str(@EmployersID)),0)+' ) = 1
				and e.Name = ge.GroupEmployerName  '+''
		--	print @cmd1
			Set @paramdef = N''+' @EmpID int Output, @GEID int Output,@Name varchar(50) Output, @GEName varchar(50) Output '
			Exec sp_executesql @cmd1,@paramdef,@EmpID Output,@GEID Output,@Name Output, @GEName Output
--
		END
		
	If @GEID is NOT  NULL and @EmpID is NOT NULL
		BEGIN
			Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.Employers 
				Set GroupEmployerTypeFlag  = Case '+ltrim(@GEID)+' When 0 then 1 When 1 then 
				Case "'+ltrim(@GEName)+'" When "'+ltrim(@Name)+'"  then 0 Else '+ltrim(@GEID)+' End
				Else '+ltrim(@GEID)+'  End
			Where EmployersID = '+ltrim(@EmpID)
	--		print @cmd
			Exec (@cmd)
		END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


