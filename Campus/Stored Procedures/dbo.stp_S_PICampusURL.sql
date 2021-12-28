if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PICampusURL]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PICampusURL]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



CREATE PROCEDURE dbo.stp_S_PICampusURL
@intPersonFlag int

AS

/********************************************************************************
FOR:		stp_S_PICampusURL
CAMPUS VERSION: [7.33727]
DATE CREATED:	[3/22/2006]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

SELECT 	ut.EE_Type_Description, curl.EE_Campus_URL
FROM	EE_Campus_URL curl
	INNER JOIN EE_URL_Type ut ON ut.EE_URL_Type_ID = curl.EE_URL_Type_ID
WHERE	curl.EE_Person_Flag = @intPersonFlag




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

