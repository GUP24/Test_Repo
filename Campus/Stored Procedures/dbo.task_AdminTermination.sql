IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[task_AdminTermination]') AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[task_AdminTermination]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_AdminTermination

AS

/******************************************************************************************
PROCEDURE NAME:	task_AdminTermination
AUTHOR:		Carlis Knight
DATE CREATED:	5/16/2005
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY		MODIFICATION
----------  	-----------   		---------------------------------------------------
2/19/2003	Tamara Nizhedorodova	Original creation
*******************************************************************************************/

SET NOCOUNT ON

SELECT  LogonID 
FROM 	Administration 
WHERE 	datediff(d, TerminationDate, getdate()) = 0

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO