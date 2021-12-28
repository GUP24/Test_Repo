if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_CNFTableKeys]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CNFTableKeys]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_CNFTableKeys
	@CNFSynchJobID int,
	@CNFTableKeysID int

AS
/********************************************************************************
FOR:		stp_S_CNFTableKeys
VERSION: 1.0
DATE CREATED:	4/23/2008
AUTHOR: 	Carlis Knight
PURPOSE:	Return the CNFTableKeysValue for a synchronization job

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

SELECT	CNFTableKeysValue
FROM	CNF_SynchronizationFeature f  
		INNER JOIN CNF_SynchronizationTableKeys tk on f.CNFSynchFeatureID = tk.CNFSynchFeatureID
WHERE	CNFSynchJobID = @CNFSynchJobID 
		and CNFTableKeysID = @CNFTableKeysID

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO