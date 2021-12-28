/****** Object:  Stored Procedure dbo.sp_get_PLIC_Files_To_Upload    Script Date: 2003-05-06 12:52:37 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_get_PLIC_Files_To_Upload]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_PLIC_Files_To_Upload]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


/****** Object:  Stored Procedure dbo.sp_get_PLIC_Files_To_Upload    Script Date: 3/15/2002 1:30:17 PM ******/
CREATE PROCEDURE [dbo].[sp_get_PLIC_Files_To_Upload]
							@iEmpID	int,
							@iJobID	int

AS

/*
EXEC sp_get_PLIC_Files_To_Upload	49, 368
*/

SET NOCOUNT ON

SELECT	Distinct FileDirectory, ISNULL(FileNamePrefix, '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName], EncryptFile
FROM	mapFileCreator AS mfc
WHERE	mfc.[mapEmployersID] = @iEmpID
AND		mfc.[mapJobsID] = @iJobID

UNION

SELECT	Distinct FileDirectory, ISNULL(FileNamePrefix, '') + ISNULL([FileName], '') + ISNULL(FileNameSuffix, '') AS [FileName], EncryptFile
FROM	mapErrorReport AS mer
WHERE	mer.[mapEmployersID] = @iEmpID
AND		mer.[mapJobsID] = @iJobID

RETURN










GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

