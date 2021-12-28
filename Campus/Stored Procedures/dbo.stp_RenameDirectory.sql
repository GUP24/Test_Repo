if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_RenameDir]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_RenameDir]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		[New Employee / Person Coverage..]
CAMPUS VERSION: [4.x]
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/
CREATE PROCEDURE dbo.stp_RenameDir
(
	@OldDirName varchar(50),
	@NewDirName varchar(50)
)

WITH ENCRYPTION
AS

Declare @tempOldDirName varchar (50)
Set @tempOldDirName = @OldDirName + '%'
--print @tempOldDirName
--Update Documents set FileName = Replace(FileName, @OldDirname, @NewDirName)
--Where FileName like @tempOldDirName

Update Documents set FileName = @NewDirName + Substring(FileName, Datalength(@OldDirName)+1, Datalength(FileName) - Datalength(@OldDirName))
Where FileName like @tempOldDirName

--Declare @FileNames varchar(100)

--declare Documents_cx cursor for
    	--select FileNames 
	--from Documents where FileNames Like @tempOldDirName'

--Open Documents_cx 
--fetch Next from Documents_cx into @FileNames 
--while (@@Fetch_Status = 0)
   	--begin

		--This example replaces the string cde in abcdefghi with xxx.
		--SELECT REPLACE('abcdefghicde','cde','xxx')
		--SELECT REPLACE(FileNames,@OldDirName,@NewDirName)
		--Update Documents set FileNames = '@FileNames'
		
	--fetch Next from Documents_cx into  @FileNames 
	--end
--close Documents_cx
--deallocate Documents_cx

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_RenameDir]  TO [eeCampus]
GO
