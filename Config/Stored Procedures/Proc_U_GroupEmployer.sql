SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_GroupEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_GroupEmployer]

GO

Create Procedure stp_U_GroupEmployer
	@GroupEmployerID int = NULL,
	@GroupEmployerName varchar(50),
	@UseGroupEmployerLogoFlag tinyint = 0,
	@UseBALogoFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,	
	@AuditLogonID int,
	@CNFServerInfoID int,
	@AdminEmailID varchar(50) = NULL,
	@AdminEmailName varchar(50)  = NULL,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/13/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the Name of the Group defined in the Campus Database

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@GroupEmployerID int
DECLARE	@GroupEmployerName varchar(50)
DECLARE	@UseGroupEmployerLogoFlag tinyint
DECLARE	@UseBALogoFlag tinyint
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @GroupEmployerName = "Development Group"
Set @UseBALogoFlag = 1
Set @UseGroupEmployerLogoFlag = 0
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @UniqueNameCount int
Declare @UniqueNameID int
Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			Set @cmd1 = N''+' Select @UniqueNameCount  = count(*), @UniqueNameID = GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.GroupEmployer Where GroupEmployerName ="'+ltrim(@GroupEmployerName)+'" Group BY GroupEmployerID'+''
			Set @paramdef = N' @UniqueNameCount int Output, @UniqueNameID int Output '
			Exec sp_executesql @cmd1,@paramdef,@UniqueNameCount Output,@UniqueNameID Output
			
			Set @cmd1 = ""
			Set @paramdef = ""
			
			If (@UniqueNameCount  = 1 and @UniqueNameID = @GroupEmployerID) OR (@UniqueNameCount is NULL AND @UniqueNameID is NULL)
				BEGIN
						If @GroupEmployerID > 0
							BEGIN
								Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.GroupEmployer
										Set	GroupEmployerName = "'+ltrim(@GroupEmployerName)+'",
											UseGroupEmployerLogoFlag = '+isnull(ltrim(str(@UseGroupEmployerLogoFlag)),0)+',
											UseBALogoFlag = '+isnull(ltrim(str(@UseBALogoFlag)),0)+',
											AdminEmailID =  '+isnull('"'+ltrim(@AdminEmailID)+'"',@Str1)+', 
											AdminEmailName =  '+isnull('"'+ltrim(@AdminEmailName)+'"',@Str1)+', 
											EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
											AuditLogonID = '+ltrim(@AuditLogonID)+'
										Where	GroupEmployerID = '+ltrim(@GroupEmployerID)
								Exec (@cmd)

								If @@Error != 0 OR @@RowCount <= 0
									GOTO RollbackTransaction
								If (@cmd is Null) OR (@cmd = "")
									GOTO RollbackTransaction

								GOTO CommitandComplete
							END
						Else
							GOTO RollbackTransaction
				END
			Else
				BEGIN
					Set @ReturnCode = 3
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult
	CommitandComplete:
		Set @ReturnCode = 0
		GOTO ReturnResult
	ReturnResult:
END	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
