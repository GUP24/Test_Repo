if exists (select * from sysobjects where id = object_id(N'[dbo].[task_RecalculateCost]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_RecalculateCost]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_RecalculateCost

AS

/*******************************************************************************
FOR:		Cost/Volume Recalculation.  
		Used by nightly tasks for Cost Processing.
CAMPUS VERSION: 6.6 
DATE CREATED:	05/16/2005 
AUTHOR: 	Carlis Knight 
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
********************************************************************************/

SET NOCOUNT ON

SELECT	DISTINCT PersonsID, EmployersID
FROM	CostProcessing
WHERE	StatusFlag = 0

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
